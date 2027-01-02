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
    # Mapped to a distinct parent Shopify Store tenant (+XEngine::Shopify::Shop+).
    #
    # == Architecture & Responsibilities
    # This model acts as an ActiveRecord persistence layer for Shopify Event
    # subscription configurations.
    #
    # Remote platform registration and unregistration are managed through
    # Shopify's Event Subscriptions GraphQL API.
    #
    # == Database Schema
    # Matches +shopify_event_subscriptions+ table layout:
    # * +id+ [+String+] - Locally generated UUID primary key.
    # * +shop_id+ [+String+] - Foreign key to +XEngine::Shopify::Shop+.
    # * +handle+ [+String+] - Locally defined Shopify Event subscription identifier.
    # * +name+ [+String+] - Human-readable label for configuration displays.
    # * +topic+ [+String+] - Shopify resource topic (e.g., +"Product"+).
    # * +actions+ [+Array+] - Resource actions that trigger event delivery.
    # * +triggers+ [+Array+] - Resource fields that trigger update deliveries.
    # * +uri+ [+String+] - Event delivery destination.
    # * +api_version+ [+String+] - Shopify API version used for the subscription.
    # * +query+ [+String+] - GraphQL query defining the delivered resource representation.
    # * +query_filter+ [+String+] - Optional Shopify search expression restricting delivery.
    #
    class EventSubscription < XEngine::Core::Model
      include XEngine::Shopify::HasGraphQLRepresentation

      # ---
      # :section: Serialization
      # ---

      # Handles JSON array encoding for SQLite3/PostgreSQL string column compatibility.
      serialize :actions, coder: JSON, type: Array
      serialize :triggers, coder: JSON, type: Array

      # ---
      # :section: GraphQL Serialization Layouts
      # ---

      # Exposes local Event subscription attributes through Shopify's GraphQL API.
      expose_graphql single: :node, multiple: :nodes do
        <<~GRAPHQL
          __typename
          ... on EventSubscription {
            handle
            topic
            actions
            triggers
            uri
            query
            queryFilter
            apiVersion
          }
        GRAPHQL
      end

      # ---
      # :section: Associations
      # ---

      # Parent store tenant owning the Event subscription.
      belongs_to :shop,
                 foreign_key: :shop_id,
                 class_name: "XEngine::Shopify::Shop",
                 inverse_of: :event_subscriptions

      # ---
      # :section: Validations
      # ---

      # Multi-tenant isolation: each handle identifies one subscription per shop.
      validates :handle,
                presence: true,
                uniqueness: { scope: :shop_id }

      validates :topic, :uri, presence: true

      # ---
      # :section: Instance Methods
      # ---

      # Formats the topic as a Shopify Event resource identifier.
      #
      # @return [String]
      def graphql_topic
        topic.to_s.presence
      end
    end
  end
end