# :stopdoc:
################################################################
################################################################
##   ________  ___  ___  ________  ________  ________      
##  |\   ____\|\  \|\  \|\   __  \|\   __  \|\   ____\     
##  \ \  \___|\ \  \\\  \ \  \|\  \ \  \|\  \ \  \___|_    
##   \ \_____  \ \   __  \ \  \\\  \ \   ____\ \_____  \   
##    \|____|\  \ \  \ \  \ \  \\\  \ \  \___|\|____|\  \  
##      ____\_\  \ \__\ \__\ \_______\ \__\     ____\_\  \ 
##     |\_________\|__|\|__|\|_______|\|__|    |\_________\
##     \|_________|                            \|_________|
## --
##  RPECK 20/07/2026 - Shop
##  Model used to manage the shop objects inside the Shopify context
################################################################
################################################################
# :startdoc:

# frozen_string_literal: true

require "json"
require "net/http"
require "uri"

module XEngine
  module Shopify
    # = Shopify Shop Model
    #
    # Represents a Shopify store tenant within the XEngine ecosystem. This model uses the
    # canonical +myshopify_domain+ as its primary immutable anchor for routing, while
    # serving as the core multi-tenant parent scoping context for Shopify resources.
    #
    # == Key Architectural Responsibilities
    # * *OAuth Lifecycle:* Manages shop-specific access and refresh tokens, including
    #   token expiry and refresh-token rotation.
    # * *API Client Factory:* Encapsulates session generation and memoized access to REST
    #   and GraphQL Admin API clients.
    # * *GraphQL Hydration Integration:* Declares field mappings consumed by
    #   +HasGraphQLRepresentation+ for automated remote metadata synchronization.
    #
    class Shop < XEngine::Core::Model
      include XEngine::Shopify::HasGraphQLRepresentation

      # =========================================================================
      # GraphQL Layout
      # =========================================================================

      # Binds endpoints, custom selection fragments, and default pipeline filters
      # utilized during automated GraphQL metadata hydration sweeps.
      expose_graphql single: :shop do
        <<~GRAPHQL
          __typename
          id
          shopify_id: id
          name
          email
          url
          currency_code:    currencyCode
          myshopify_domain: myshopifyDomain
          created_at:       createdAt
        GRAPHQL
      end

      # =========================================================================
      # Associations
      # =========================================================================

      # Core domain associations scoped directly to this store instance.
      # Destroying a shop cascades to its associated records.

      has_many :collections,
               class_name: "XEngine::Shopify::Collection",
               inverse_of: :shop,
               dependent: :destroy

      has_many :products,
               class_name: "XEngine::Shopify::Product",
               inverse_of: :shop,
               dependent: :destroy

      has_many :orders,
               class_name: "XEngine::Shopify::Order",
               inverse_of: :shop,
               dependent: :destroy

      has_many :bulk_operations,
               class_name: "XEngine::Shopify::BulkOperation",
               inverse_of: :shop,
               dependent: :destroy

      has_many :webhook_subscriptions,
               class_name: "XEngine::Shopify::WebhookSubscription",
               inverse_of: :shop,
               dependent: :destroy

      has_many :product_media,
               class_name: "XEngine::Shopify::ProductMedia",
               inverse_of: :shop,
               dependent: :destroy

      has_many :metafields,
               class_name: "XEngine::Shopify::Metafield",
               inverse_of: :shop,
               dependent: :destroy

      has_many :metaobjects,
               class_name: "XEngine::Shopify::Metaobject",
               inverse_of: :shop,
               dependent: :destroy

      # =========================================================================
      # Validations
      # =========================================================================

      validates :myshopify_domain, presence: true, uniqueness: true

      # =========================================================================
      # Scopes
      # =========================================================================

      scope :installed,   -> { where.not(installed_at: nil) }
      scope :uninstalled, -> { where.not(uninstalled_at: nil) }
      scope :active,      -> { installed.where(uninstalled_at: nil) }

      # =========================================================================
      # API Client & Session Interface
      # =========================================================================

      # Instantiates a Shopify API session for outbound API execution calls.
      #
      # @return [ShopifyAPI::Auth::Session] Active API authorization session configured with store context.
      def to_shopify_session
        ShopifyAPI::Auth::Session.new(
          shop: myshopify_domain,
          access_token: access_token
        )
      end

      # Returns an instance-level GraphQL Admin API Client initialized for this specific store context.
      #
      # Client construction is memoized per model instance to prevent redundant session initializations
      # during iterative processing loops.
      #
      # @return [ShopifyAPI::Clients::Graphql::Admin] The initialized GraphQL Admin API client instance.
      def graphql_client
        @graphql_client ||= ShopifyAPI::Clients::Graphql::Admin.new(
          session: to_shopify_session
        )
      end

      # Returns an instance-level REST Admin API Client initialized for this specific store context.
      #
      # Client construction is memoized per model instance to prevent redundant session initializations
      # during iterative processing loops.
      #
      # @return [ShopifyAPI::Clients::Rest::Admin] The initialized REST Admin API client instance.
      def rest_client
        @rest_client ||= ShopifyAPI::Clients::Rest::Admin.new(
          session: to_shopify_session
        )
      end

      # Resets memoized API client instances forcing session re-initialization on subsequent calls
      # (e.g. after OAuth access token refreshes).
      #
      # @return [void]
      def clear_api_clients!
        @graphql_client = nil
        @rest_client    = nil
      end

      # =========================================================================
      # OAuth Lifecycle
      # =========================================================================

      # Evaluates whether the currently stored OAuth access token is valid and safe for
      # outbound requests, enforcing a defensive 5-minute buffer before expiration.
      #
      # @return [Boolean] +true+ if the token is present and unexpired; +false+ otherwise.
      def access_token_valid?
        access_token.present? &&
          access_token_expires_at.present? &&
          access_token_expires_at > 5.minutes.from_now
      end

      # Refreshes the shop's OAuth access token using its stored refresh token.
      #
      # Uses a database row lock to prevent concurrent refresh attempts from
      # exchanging the same refresh token. Shopify rotates both tokens on every
      # successful refresh, so the replacement pair is persisted together.
      #
      # @return [Shop] The shop with its refreshed OAuth credentials.
      # @raise [RuntimeError] If the refresh token is missing, expired, or Shopify rejects the request.
      def refresh_access_token
        with_lock do
          # Another process may have refreshed the token while this process waited.
          next if access_token_valid?

          raise "Shopify refresh token is missing." if refresh_token.blank?

          if refresh_token_expires_at.blank? || refresh_token_expires_at <= Time.current
            raise "Shopify refresh token has expired; the shop must be re-authorized."
          end

          client = XEngine::Application["shopify"]

          raise "Shopify API key is not configured." if client.config.api_key.blank?
          raise "Shopify API secret is not configured." if client.config.api_secret.blank?

          uri = URI::HTTPS.build(
            host: myshopify_domain,
            path: "/admin/oauth/access_token"
          )

          params = {
            client_id: client.config.api_key,
            client_secret: client.config.api_secret,
            grant_type: "refresh_token",
            refresh_token: refresh_token
          }

          response = Net::HTTP.start(
            uri.host,
            uri.port,
            use_ssl: true,
            open_timeout: 5,
            read_timeout: 15
          ) do |http|
            request = Net::HTTP::Post.new(uri)
            request["Content-Type"] = "application/x-www-form-urlencoded"
            request["Accept"] = "application/json"
            request.body = URI.encode_www_form(params)

            http.request(request)
          end

          payload = begin
            JSON.parse(response.body)
          rescue JSON::ParserError
            raise "Shopify returned an invalid token response (HTTP #{response.code})."
          end

          unless response.is_a?(Net::HTTPSuccess)
            error = payload["error_description"] || payload["error"] || response.message
            raise "Shopify token refresh failed (HTTP #{response.code}): #{error}"
          end

          access_expires_in = Integer(payload.fetch("expires_in"))
          refresh_expires_in = Integer(payload.fetch("refresh_token_expires_in"))

          new_access_token = payload.fetch("access_token")
          new_refresh_token = payload.fetch("refresh_token")

          unless new_access_token.present? &&
                 new_refresh_token.present? &&
                 access_expires_in.positive? &&
                 refresh_expires_in.positive?
            raise "Shopify returned incomplete or invalid token credentials."
          end

          update!(
            access_token: new_access_token,
            access_token_expires_at: Time.current + access_expires_in.seconds,
            refresh_token: new_refresh_token,
            refresh_token_expires_at: Time.current + refresh_expires_in.seconds
          )

          clear_api_clients!
        end

        self
      end
    end
  end
end
