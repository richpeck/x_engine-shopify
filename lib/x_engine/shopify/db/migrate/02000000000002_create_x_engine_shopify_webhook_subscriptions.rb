# :stopdoc:
################################################################
################################################################
##   ___       __   _______   ________  ___  ___  ________  ________  ___  __    ________      
##  |\\  \\     |\\  \\|\\  ___ \\ |\\   __  \\|\\  \\|\\  \\|\\   __  \\|\\   __  \\|\\  \\|\\  \\ |\\   ____\\     
##  \\ \\  \\    \\ \\  \\ \\   __/|\\ \\  \\|\\ /\\ \\  \\\\  \\ \\  \\|\\  \\ \\  \\|\\  \\ \\  \\/  /|\\ \\  \\___|_    
##   \\ \\  \\  __\\ \\  \\ \\  \\_|/_\\ \\   __  \\ \\   __  \\ \\  \\\\  \\ \\  \\\\  \\ \\   ___  \\ \\_____  \\   
##    \\ \\  \\|\\__\\_\\  \\ \\  \\_|\\ \\ \\  \\|\\  \\ \\  \\ \\  \\\\  \\ \\  \\\\  \\ \\  \\\\ \\  \\|____|\\  \\  
##     \\ \\____________\\ \\_______\\ \\_______\\ \\__\\ \\__\\ \\_______\\ \\_______\\ \\__\\\\ \\__\\____\\_\\  \\ 
##      \\|____________|\\|_______|\\|_______|\\|__|\\|__|\\|_______|\\|_______|\\|__| \\|__|\\_________\\
##                                                                                 \\|_________|
##  --
##  RPECK 23/04/2026 - Shopify Webhook Subscriptions Migration
##  Defines the schema for Shopify stores within XEngine.
################################################################
################################################################

# frozen_string_literal: true

# = Shopify Webhooks Database Provisioner
#
# Generates the multi-tenant tracking schema required to register, monitor, 
# and selectively filter asynchronous event notifications dispatched from 
# the Shopify API cluster (+XEngine::Shopify::WebhookSubscription+).
#
# == Schema Layout Matrix
# [id]         Locally generated UUID primary key.
# [shop_id]    The +uuid+ reference link to the owner store model.
# [shopify_id] The Shopify remote subscription ID (GraphQL GID or numeric ID).
# [name]       A human-readable label identifying the registration context.
# [topic]      The event string token identifying the hook context (e.g., <tt>orders/create</tt>).
# [uri]        The target callback endpoint URI or URL destination registered with Shopify.
# [api_version] The Shopify API version string associated with the subscription payload.
# [filter]     An optional GraphQL-compliant matching string used by Shopify to isolate specific payloads.
# [fields]     An optional comma-separated string array restricting dimensions of the incoming resource payload data layer.
# [status]     The local lifecycle state (disabled, active, or failing).
# [notes]      Text block for logging application exceptions, failure tracing, or system alert states.
# [created_at] Standard ActiveRecord timestamp.
# [updated_at] Standard ActiveRecord timestamp.
#
class CreateXEngineShopifyWebhookSubscriptions < XEngine::Core::Database::Migration

  # Executes schema generation transformations on the target database engine layer.
  #
  # === Returns
  # * +void+
  #
  def up
    create_table table_name, **table_options do |t|

      # Belonging Shop (UUID Scope)
      t.belongs_to :shop,
                   type: :uuid,
                   foreign_key: { to_table: shop_table, on_delete: :cascade },
                   null: false,
                   index: true

      # Metadata & Human Interface
      t.string :name, null: true

      # Shopify Remote Identity & Settings
      t.string :shopify_id, null: true
      t.string :topic, null: false, index: true
      t.text   :uri, null: true
      t.string :api_version, null: true

      # Payload Filtering & Query Optimizations
      t.text   :filter, null: true
      t.text   :fields, null: true

      # State & Operational Tracking
      t.string :status, null: false, default: "disabled"
      t.text   :notes

      t.timestamps

      # Remote identity is unique within each tenant shop.
      t.index [:shop_id, :shopify_id], unique: true, name: "idx_shopify_webhooks_shopify_id"

      # Compound index supporting multi-endpoint configurations per topic
      t.index [:shop_id, :topic, :uri], unique: true, name: "idx_shopify_webhooks_shop_topic_uri"
    end
  end

  private

  # Resolves the database target table directly from the Webhook model class.
  #
  # @return [String]
  def table_name
    @table_name ||= XEngine::Shopify::WebhookSubscription.table_name
  end

  # Resolves the fully namespaced physical table string value for the parent +Shop+ resource.
  #
  # === Returns
  # * +String+:: The exact calculated table string target (e.g., +"xe_shopify_shops"+).
  #
  def shop_table
    @shop_table ||= XEngine::Shopify::Shop.table_name
  end
end