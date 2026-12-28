####################################
####################################
##   _____ ______   _______  _________  ________  ________ ___  _______   ___       ________     
##  |\   _ \  _   \|\  ___ \|\___   ___\\   __  \|\  _____\\  \|\  ___ \ |\  \     |\   ___ \    
##  \ \  \\\__\ \  \ \   __/\|___ \  \_\ \  \|\  \ \  \__/\ \  \ \   __/|\ \  \    \ \  \_|\ \   
##   \ \  \\|__| \  \ \  \_|/__  \ \  \ \ \   __  \ \   __\\ \  \ \  \_|/_\ \  \    \ \  \ \\ \  
##    \ \  \    \ \  \ \  \_|\ \  \ \  \ \ \  \ \  \ \  \_| \ \  \ \  \_|\ \ \  \____\ \  \_\\ \ 
##     \ \__\    \ \__\ \_______\  \ \__\ \ \__\ \__\ \__\   \ \__\ \_______\ \_______\ \_______\
##      \|__|     \|__|\|_______|   \|__|  \|__|\|__|\|__|    \|__|\|_______|\|_______|\|_______|                                                                                             
##                                                                  
##  --
##  RPECK 21/06/2026 - Metafield Migration
##  Provisions the polymorphic tracking architecture for storing Shopify custom attributes.
################################################################
################################################################

# frozen_string_literal: true

# = Shopify Metafield Database Provisioner
#
# Generates the data storage schema layout for high-volume custom metafields. 
# Implements a light, efficient polymorphic structure linked to the parent shop context (+XEngine::Shopify::Metafield+).
#
# == Schema Layout Matrix
# [id]              Locally generated UUID primary key.
# [shopify_id]      Shopify Global ID identifying the metafield.
# [shop_id]         UUID foreign key referencing the owner shop profile.
# [objectable_type] Polymorphic type string for the owner record.
# [objectable_id]   Shopify GID of the owning resource.
# [namespace]       Structural namespace grouping key for the metafield.
# [key]             Unique key identifier for the metafield within its namespace.
# [value]           Serialized or raw string value of the metafield.
# [created_at]      Standard ActiveRecord timestamp.
# [updated_at]      Standard ActiveRecord timestamp.
#
class CreateXEngineShopifyMetafields < XEngine::Core::Database::Migration

  # Executes schema generation transformations on the target database engine layer.
  #
  # @return [void]
  def up
    create_table table_name, **table_options do |t|

      # Shopify identity
      t.string :shopify_id

      # Parent Store Association Scope Boundary
      t.belongs_to :shop,
                   type: :uuid,
                   foreign_key: { to_table: shop_table, on_delete: :cascade },
                   null: false

      # Polymorphic Owner References (Shopify GIDs)
      t.belongs_to :objectable,
                   polymorphic: true,
                   type: :string,
                   null: false,
                   index: false

      # Structural Metadata Keyspace
      t.string :namespace, null: false
      t.string :key,       null: false
      t.text   :value,     null: false

      t.timestamps

      # Shopify identity lookup.
      t.index [:shop_id, :shopify_id],
              unique: true,
              name: "idx_xe_shopify_metafields_shopify_id"

      # Indexes for Polymorphic Queries and Rapid Scans
      t.index [:objectable_type, :objectable_id], 
              name: "idx_xe_shopify_metafields_poly"

      # Structural Uniqueness Constraints to prevent synchronization duplicate collisions
      t.index [:objectable_type, :objectable_id, :namespace, :key], 
              unique: true, 
              name: "idx_xe_shopify_metafields_uniq_key"
    end
  end

  private

  # Resolves the database target table directly from the Metafield model class.
  #
  # @return [String]
  def table_name
    @table_name ||= XEngine::Shopify::Metafield.table_name
  end

  # Resolves the fully namespaced physical table string value for the primary Shop resource.
  #
  # @return [String]
  def shop_table
    @shop_table ||= XEngine::Shopify::Shop.table_name
  end

end