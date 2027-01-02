# :stopdoc:
################################################################
################################################################
##   _______   ___      ___ _______   ________   _________   
##  |\\  ___ \\ |\\  \\    /  /|\\  ___ \\ |\\   ___  \\|\\___   ___\\ 
##  \\ \\   __/|\\ \\  \\  /  / | \\   __/|\\ \\  \\\\ \\  \\|___ \\  \\_| 
##   \\ \\  \\_|/_\\ \\  \\/  / / \\ \\  \\_|/_\\ \\  \\\\ \\  \\   \\ \\  \\  
##    \\ \\  \\_|\\ \\ \\    / /   \\ \\  \\_|\\ \\ \\  \\\\ \\  \\   \\ \\  \\ 
##     \\ \\_______\\ \\__/ /     \\ \\_______\\ \\__\\\\ \\__\\   \\ \\__\\
##      \\|_______|\\|__|/       \\|_______|\\|__| \\|__|    \\|__|
##  --
##  RPECK 02/01/2027 - Shopify Event Subscription Model
##  Manages multi-tenant Event subscription configurations
################################################################
################################################################
# :startdoc:

# frozen_string_literal: true

module XEngine
  module Shopify
    # = Shopify Event Subscription Model
    #
    # Stores the configuration for an Event subscription registered with Shopify.
    # Each subscription belongs to a single Shopify store and is identified remotely
    # by its locally assigned +handle+.
    #
    # Shopify's Event Subscriptions GraphQL API manages remote registration.
    # The +query+ attribute defines the resource representation Shopify delivers.
    #
    class EventSubscription < XEngine::Core::Model
      REGISTER_MUTATION = <<~GRAPHQL.freeze
        mutation EventSubscriptionsSet($eventSubscriptions: [EventSubscriptionInput!]!) {
          eventSubscriptionsSet(eventSubscriptions: $eventSubscriptions) {
            eventSubscriptions {
              handle
              topic
              actions
              triggers
              uri
              query
              queryFilter
              apiVersion
            }
            userErrors {
              field
              message
            }
          }
        }
      GRAPHQL

      UNREGISTER_MUTATION = <<~GRAPHQL.freeze
        mutation EventSubscriptionDelete($handle: String!) {
          eventSubscriptionDelete(handle: $handle) {
            deletedEventSubscriptionHandle
            userErrors {
              field
              message
            }
          }
        }
      GRAPHQL

      REGISTERED_QUERY = <<~GRAPHQL.freeze
        query EventSubscription($handle: String!) {
          eventSubscription(handle: $handle) {
            handle
          }
        }
      GRAPHQL

      belongs_to :shop,
                 foreign_key: :shop_id,
                 class_name: "XEngine::Shopify::Shop",
                 inverse_of: :event_subscriptions

      validates :handle,
                presence: true,
                uniqueness: { scope: :shop_id }

      validates :topic, :uri, presence: true

      # Creates or replaces this subscription in the authenticated Shopify shop.
      #
      # Shopify matches subscriptions by +handle+, so this operation is safe to
      # repeat when the local configuration changes.
      #
      # @return [EventSubscription] This subscription.
      # @raise [ActiveRecord::RecordInvalid] If the local configuration is invalid.
      # @raise [RuntimeError] If Shopify rejects the registration.
      def register!
        validate!

        data = graphql_data!(
          REGISTER_MUTATION,
          eventSubscriptions: [registration_attributes]
        )

        payload = data.fetch("eventSubscriptionsSet")
        raise_user_errors!(payload.fetch("userErrors"))

        raise "Shopify did not return the registered event subscription." if payload["eventSubscriptions"].blank?

        self
      end

      # Deletes this subscription from the authenticated Shopify shop.
      #
      # @return [EventSubscription] This subscription.
      # @raise [RuntimeError] If Shopify rejects the deletion.
      def unregister!
        data = graphql_data!(
          UNREGISTER_MUTATION,
          handle: handle
        )

        payload = data.fetch("eventSubscriptionDelete")
        raise_user_errors!(payload.fetch("userErrors"))

        self
      end

      # Checks whether Shopify currently has this subscription registered.
      #
      # @return [Boolean] +true+ when Shopify returns a subscription for this handle.
      # @raise [RuntimeError] If the Shopify query fails.
      def registered?
        data = graphql_data!(
          REGISTERED_QUERY,
          handle: handle
        )

        data["eventSubscription"].present?
      end

      private

      # Builds the complete configuration expected by EventSubscriptionInput.
      #
      # @return [Hash] Shopify GraphQL input attributes.
      def registration_attributes
        {
          handle: handle,
          topic: topic,
          actions: Array(actions).map { |action| action.to_s.upcase },
          triggers: Array(triggers),
          uri: uri,
          query: query,
          queryFilter: query_filter
        }
      end

      # Executes a GraphQL request and returns its data, raising top-level errors.
      #
      # @param document [String] GraphQL query or mutation document.
      # @param variables [Hash] GraphQL variables.
      # @return [Hash] GraphQL response data.
      def graphql_data!(document, **variables)
        response = shop.graphql_client.query(
          query: document,
          variables: variables
        )

        body = response.body
        errors = body["errors"] || []

        if errors.any?
          messages = errors.map { |error| error["message"] }.compact
          raise "Shopify GraphQL error: #{messages.join("; ")}"
        end

        body.fetch("data")
      end

      # Raises when Shopify returns mutation-level user errors.
      #
      # @param errors [Array<Hash>] Shopify mutation user errors.
      # @return [void]
      def raise_user_errors!(errors)
        return if errors.blank?

        messages = errors.map do |error|
          field = Array(error["field"]).join(".")
          [field.presence, error["message"]].compact.join(": ")
        end

        raise "Shopify event subscription error: #{messages.join("; ")}"
      end
    end
  end
end
