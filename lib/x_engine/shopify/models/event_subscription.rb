# :stopdoc:
################################################################
################################################################
##   _______   ___      ___ _______   ________   _________   
##  |\  ___ \ |\  \    /  /|\  ___ \ |\   ___  \|\___   ___\ 
##  \ \   __/|\ \  \  /  / | \   __/|\ \  \\ \  \|___ \  \_| 
##   \ \  \_|/_\ \  \/  / / \ \  \_|/_\ \  \\ \  \   \ \  \  
##    \ \  \_|\ \ \    / /   \ \  \_|\ \ \  \\ \  \   \ \  \ 
##     \ \_______\ \__/ /     \ \_______\ \__\\ \__\   \ \__\
##      \|_______|\|__|/       \|_______|\|__| \|__|    \|__|    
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

      include XEngine::Shopify::Concerns::GraphQLExecutable

      # =========================================================================
      # GraphQL Documents
      # =========================================================================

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

      # =========================================================================
      # Associations
      # =========================================================================

      belongs_to :shop,
                 foreign_key: :shop_id,
                 class_name: "XEngine::Shopify::Shop",
                 inverse_of: :event_subscriptions

      # =========================================================================
      # Validations
      # =========================================================================

      validates :handle,
                presence: true,
                uniqueness: { scope: :shop_id }

      validates :topic, :uri, presence: true

      # =========================================================================
      # Registration
      # =========================================================================

      # Creates or replaces this subscription in the authenticated Shopify shop.
      #
      # Shopify matches subscriptions by +handle+, so this operation is safe to
      # repeat when the local configuration changes.
      #
      # @return [EventSubscription] This subscription.
      # @raise [ActiveRecord::RecordInvalid] If the local configuration is invalid.
      # @raise [GraphQLExecutable::ExecutionError] If Shopify rejects registration.
      def register!
        validate!

        result = execute_graphql(
          query: REGISTER_MUTATION,
          variables: {
            eventSubscriptions: [registration_attributes]
          },
          result_key: "eventSubscriptionsSet"
        )

        if result["eventSubscriptions"].blank?
          raise GraphQLExecutable::ExecutionError,
                ["Shopify did not return the registered event subscription."]
        end

        self
      end

      # Deletes this subscription from the authenticated Shopify shop.
      #
      # @return [EventSubscription] This subscription.
      # @raise [GraphQLExecutable::ExecutionError] If Shopify rejects deletion.
      def unregister!
        execute_graphql(
          query: UNREGISTER_MUTATION,
          variables: {
            handle: handle
          },
          result_key: "eventSubscriptionDelete"
        )

        self
      end

      # Checks whether Shopify currently has this subscription registered.
      #
      # @return [Boolean] +true+ when Shopify returns a subscription for this handle.
      # @raise [GraphQLExecutable::ExecutionError] If the Shopify query fails.
      def registered?
        data = execute_graphql(
          query: REGISTERED_QUERY,
          variables: {
            handle: handle
          }
        )

        data["eventSubscription"].present?
      end

      private

      # =========================================================================
      # GraphQL Helpers
      # =========================================================================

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

    end
  end
end
