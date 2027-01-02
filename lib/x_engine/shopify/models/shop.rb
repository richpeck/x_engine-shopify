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
    # * *API Client Factory:* Encapsulates session generation and memoized access to the
    #   GraphQL Admin API client.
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

      has_many :event_subscriptions,
               class_name: "XEngine::Shopify::EventSubscription",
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

      # Resets the memoized GraphQL client after OAuth access token refreshes.
      #
      # @return [void]
      def clear_graphql_client!
        @graphql_client = nil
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

      # Refreshes the shop's OAuth credentials using Shopify's native refresh-token API.
      #
      # Uses a database row lock to prevent concurrent refresh attempts from exchanging
      # the same refresh token. Shopify rotates both tokens on every successful refresh,
      # so the replacement credentials are persisted together.
      #
      # @return [Shop] The shop with its refreshed OAuth credentials.
      # @raise [RuntimeError] If the refresh token is missing or expired.
      def refresh_access_token
        with_lock do
          # Another process may have refreshed the token while this process waited.
          next if access_token_valid?

          raise "Shopify refresh token is missing." if refresh_token.blank?

          if refresh_token_expires_at.blank? || refresh_token_expires_at <= Time.current
            raise "Shopify refresh token has expired; the shop must be re-authorized."
          end

          session = ShopifyAPI::Auth::RefreshToken.refresh_access_token(
            shop: shopify_domain,
            refresh_token: refresh_token
          )

          update!(
            access_token: session.access_token,
            access_token_expires_at: session.expires,
            refresh_token: session.refresh_token,
            refresh_token_expires_at: session.refresh_token_expires
          )

          clear_graphql_client!
        end

        self
      end
    end
  end
end