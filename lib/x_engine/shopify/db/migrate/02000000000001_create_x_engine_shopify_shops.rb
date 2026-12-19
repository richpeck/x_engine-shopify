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
##  --
##  RPECK 23/04/2026 - Shopify Shops Migration
##  Defines the schema for Shopify stores within XEngine.
################################################################
################################################################
# :startdoc:

# frozen_string_literal: true

# = Shopify Shops Database Provisioner
#
# Generates the multi-tenant tracking schema required to anchor individual
# Shopify merchant environments within the platform core (+XEngine::Shopify::Shop+).
#
# Each shop represents an independently authorised Shopify store connected
# through the platform's shared Shopify OAuth application.
#
# == Schema Layout Matrix
# [id]                       System-managed unique primary key handling tenant
#                            routing safely using a native +UUID+ format.
# [name]                     The friendly visual display name assigned to the store.
# [myshopify_domain]         The permanent immutable canonical lookup domain
#                            (e.g., <tt>"example.myshopify.com"</tt>).
# [shopify_gid]              The Shopify GraphQL global identifier for the store.
# [email]                    The primary store communication address.
# [url]                      The external storefront website address.
# [currency_code]            The standard ISO 4217 three-letter currency code
#                            (Default: <tt>"USD"</tt>).
# [country_code]             The ISO 3166-1 alpha-2 country code for the store.
# [timezone]                 The store's configured IANA timezone identifier.
# [access_token]             The shop-specific OAuth access token. Must be
#                            encrypted at rest and excluded from API responses.
# [access_token_expires_at]  The expiry timestamp of the current access token.
# [refresh_token]            The shop-specific OAuth refresh token. Must be
#                            encrypted at rest and excluded from API responses.
# [refresh_token_expires_at] The expiry timestamp of the current refresh token.
# [access_scopes]            The OAuth permission scopes granted by the merchant,
#                            stored as a JSON array.
# [installed_at]             The timestamp of the successful Shopify app installation.
# [uninstalled_at]           The timestamp when the Shopify app was uninstalled.
#
# == Architectural Guardrails
# * *Shared OAuth Application:* All merchant stores authorise the same Shopify
#   application using centrally configured client credentials.
# * *Isolated Authorisation:* Each shop maintains its own access token,
#   refresh token and granted permission scopes.
# * *Credential Protection:* Access and refresh tokens must never be exposed
#   through ordinary resource API responses.
# * *Strict Domain Segregation:* Enforces a database-level unique index on
#   +myshopify_domain+ to guarantee distinct merchant routing.
# * *Installation Lifecycle:* Installation and uninstallation timestamps
#   track the authorisation lifecycle independently of record creation.
# * *Token Lifecycle:* Expiry timestamps allow the backend to refresh tokens
#   before they expire without requiring merchant intervention.
#
class CreateXEngineShopifyShops < XEngine::Core::Database::Migration

  # Executes schema generation transformations on the target database engine layer.
  #
  # @return [void]
  def up

    create_table table_name, **table_options do |t|
      # Store identity
      t.string  :name
      t.integer :store_type
      t.string  :myshopify_domain, null: false, index: {
        unique: true,
        name: "idx_xe_shopify_shops_unique_domain"
      }
      
      t.string   :shopify_gid
      t.string   :email
      t.string   :url
      t.string   :currency_code, default: "USD"
      t.string   :country_code
      t.string   :timezone

      # OAuth
      t.string   :access_token
      t.datetime :access_token_expires_at
      t.string   :refresh_token
      t.datetime :refresh_token_expires_at
      t.json     :access_scopes, default: [], null: false
      t.datetime :installed_at
      t.datetime :uninstalled_at

      t.timestamps
    end
  end

  private

  # Resolves the database target table directly from the Shop model class.
  #
  # @return [String]
  def table_name
    @table_name ||= XEngine::Shopify::Shop.table_name
  end

end