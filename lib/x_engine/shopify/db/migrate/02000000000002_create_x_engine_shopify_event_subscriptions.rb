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
##  RPECK 02/01/2027 - Shopify Event Subscriptions Migration
##  Defines the schema for Shopify Event subscriptions within XEngine.
################################################################
################################################################

# frozen_string_literal: true

# = Shopify Event Subscriptions Database Provisioner
#
# Generates the multi-tenant tracking schema required to register, monitor,
# and configure asynchronous event notifications dispatched from the Shopify
# API cluster (+XEngine::Shopify::EventSubscription+).
#
# == Schema Layout Matrix
# [id]           Locally generated UUID primary key.
# [shop_id]      The +uuid+ reference link to the owner store model.
# [name]         A human-readable label identifying the registration context.
# [handle]       The locally defined Shopify Event subscription identifier.
# [topic]        The Shopify resource topic associated with the subscription.
# [actions]      JSON array of resource actions that trigger delivery.
# [triggers]     JSON array of resource fields that trigger update deliveries.
# [uri]          The target callback endpoint URI or URL destination.
# [api_version]  The Shopify API version used when registering the subscription.
# [query]        GraphQL query defining the delivered resource representation.
# [query_filter] Optional Shopify search expression restricting event delivery.
# [created_at]   Standard ActiveRecord timestamp.
# [updated_at]   Standard ActiveRecord timestamp.
#
class CreateXEngineShopifyEventSubscriptions < XEngine::Core::Database::Migration

  # Executes schema generation transformations on the target database engine layer.
  #
  # @return [void]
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

      # Shopify Event Identity & Configuration
      t.string :handle, null: false
      t.string :topic, null: false
      t.jsonb  :actions, null: false, default: []
      t.jsonb  :triggers, null: false, default: []
      t.text   :uri, null: false
      t.string :api_version, null: true

      # GraphQL Payload Configuration
      t.text :query, null: true
      t.text :query_filter, null: true

      t.timestamps

      # A handle uniquely identifies an Event subscription within a shop.
      t.index [:shop_id, :handle],
              unique: true,
              name: "idx_xe_shopify_events_shop_handle"

      # Supports retrieving subscriptions by topic within a shop.
      t.index [:shop_id, :topic],
              name: "idx_xe_shopify_events_shop_topic"
    end
  end

  private

  # Resolves the database target table directly from the EventSubscription model.
  #
  # @return [String]
  def table_name
    @table_name ||= XEngine::Shopify::EventSubscription.table_name
  end

  # Resolves the fully namespaced physical table string value for the parent Shop resource.
  #
  # @return [String]
  def shop_table
    @shop_table ||= XEngine::Shopify::Shop.table_name
  end
end