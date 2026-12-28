# :stopdoc:
################################################################
################################################################
##   _____ ______   _______   ________  ___  ________     
##  |\   _ \  _   \|\  ___ \ |\   ___ \|\  \|\   __  \    
##  \ \  \\\__\ \  \ \   __/|\ \  \_|\ \ \  \ \  \|\  \   
##   \ \  \\|__| \  \ \  \_|/_\ \  \ \\ \ \  \ \   __  \  
##    \ \  \    \ \  \ \  \_|\ \ \  \_\\ \ \  \ \  \ \  \ 
##     \ \__\    \ \__\ \_______\ \_______\ \__\ \__\ \__\
##      \|__|     \|__|\|_______|\|_______|\|__|\|__|\|__|     
##  --
##  RPECK 06/06/2026 - Shopify Product Media Migration
##  Defines the schema for product media assets within XEngine.
################################################################
################################################################

# frozen_string_literal: true

# = Shopify Product Media Database Provisioner
#
# Generates the multi-tenant tracking schema required to store and manage 
# rich media resources synchronized from the Shopify API cluster (+XEngine::Shopify::ProductMedia+).
#
# == Schema Layout Matrix
# [id]         Locally generated UUID primary key.
# [type]       Single Table Inheritance (STI) discriminator token (e.g., +XEngine::Shopify::MediaImage+).
# [shop_id]    The reference link matching the owner store model.
# [mediable_id] Shopify GID of the parent Product or ProductVariant resource.
# [mediable_type] Polymorphic parent resource type.
# [shopify_id] Shopify Global ID used as the external relationship key for Shopify resources.
# [url]        The static CDN location string for the asset payload.
# [height]     The pixel elevation footprint of the media asset.
# [width]      The pixel dimensional spread of the media asset.
# [alt]        The text accessibility fallback string for SEO or display rendering.
# [position]   Display sequence index on the parent product layout.
# [meta]       A schema-less JSON block handling customizable platform metadata parameters.
# [created_at] Standard ActiveRecord timestamp.
# [updated_at] Standard ActiveRecord timestamp.
#
class CreateXEngineShopifyProductMedia < XEngine::Core::Database::Migration

  # Executes schema generation transformations on the target database engine layer.
  #
  # @return [void]
  def up 

      # Use a local UUID primary key; Shopify GIDs identify this media and its parent resource.
      create_table table_name, **table_options do |t|

        t.belongs_to :shop, type: :uuid, foreign_key: { to_table: shop_table, on_delete: :cascade }, null: false, index: true
        
        # Shopify GID relationship to either a Product or ProductVariant.
        t.references :mediable, polymorphic: true, type: :string, index: false, null: true

        # Shopify identity
        t.string :shopify_id, null: true

        # STI Discriminator Column
        t.string :type, null: false, index: true

        # Core Media Attributes
        t.string  :url
        t.integer :height
        t.integer :width
        t.string  :alt

        # Open tracking config block consistent with engine schemas
        t.json :meta, default: {}, null: false

        t.timestamps 

        # Compound index for polymorphic parent lookups
        t.index [:mediable_type, :mediable_id], name: "index_#{table_name}_on_mediable"

        # Shopify GIDs are unique within a tenant and serve as relationship keys for other resources.
        t.index [:shop_id, :shopify_id], unique: true, name: "index_#{table_name}_on_shop_id_and_shopify_id"

      end

      add_index table_name, [:mediable_id, :mediable_type, :type], name: "index_#{table_name}_on_mediable_and_type"
    end

  private

  # Resolves the database target table directly from the ProductMedia model class.
  #
  # @return [String]
  def table_name
    @table_name ||= XEngine::Shopify::ProductMedia.table_name
  end

  # Resolves the fully namespaced physical table string value for the parent +Shop+ resource.
  #
  # @return [String]
  def shop_table
    @shop_table ||= XEngine::Shopify::Shop.table_name
  end

end