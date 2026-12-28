# :stopdoc:
################################################################
################################################################
##   ________  ________  ________  ________  ___  ___  ________ _________  ________      
##  |\   __  \|\   __  \|\   __  \|\   ___ \|\  \|\  \|\   ____\\___   ___\\   ____\     
##  \ \  \|\  \ \  \|\  \ \  \|\  \ \  \_|\ \ \  \\\  \ \  \___\|___ \  \_\ \  \___|_    
##   \ \   ____\ \   _  _\ \  \\\  \ \  \ \\ \ \  \\\  \ \  \       \ \  \ \ \_____  \   
##    \ \  \___|\ \  \\  \\ \  \\\  \ \  \_\\ \ \  \\\  \ \  \____   \ \  \ \|____|\  \  
##     \ \__\    \ \__\\ _\\ \_______\ \_______\ \_______\ \_______\  \ \__\  ____\_\  \ 
##      \|__|     \|__|\|__|\|_______|\|_______|\|_______|\|_______|   \|__| |\_________\
##                                                                           \|_________|
##  --
##  RPECK 06/06/2026 - Shopify Product Media Migration
##  Defines the schema for product media assets within XEngine.
################################################################
################################################################

# frozen_string_literal: true

# = Shopify Product Database Provisioner
#
# Generates the multi-tenant catalogue schema required to store, manage, and
# query Shopify products synchronized from the Shopify Admin API.
#
# Product stores catalogue-level information and aggregate values.
# Variant-specific pricing and inventory configuration are stored on
# +XEngine::Shopify::ProductVariant+.
#
# == Schema Layout Matrix
# [id]                 Bigint primary key matching the naked numeric Shopify GID.
# [shop_id]            Foreign key UUID reference matching the owning store.
# [title]              Product display title.
# [handle]             URL-friendly product identifier, scoped to the shop.
# [description]        Product description HTML payload.
# [vendor]             Brand or manufacturer name.
# [product_type]       Merchant-defined product categorization.
# [status]             Shopify product publication status.
# [media_count]        Aggregate number of associated media assets.
# [variant_count]      Aggregate number of associated product variants.
# [total_inventory]    Aggregate inventory quantity across product variants.
# [published_at]       Product publication timestamp.
# [featured_image_id]  Loose bigint pointer to the primary product image.
# [created_at]         Standard ActiveRecord timestamp.
# [updated_at]         Standard ActiveRecord timestamp.
#
class CreateXEngineShopifyProducts < XEngine::Core::Database::Migration

  # Executes schema generation transformations on the target database engine layer.
  #
  # @return [void]
  def up
    # Allocate bigint to id column to override the global UUID default strategy.
    # Ensures we are able to use the numeric GID from Shopify as the naked table primary key identifier.
    localized_options = table_options.merge(id: :bigint, default: nil)

    create_table table_name, **localized_options do |t|

      # Multi-Tenant Ownership
      t.belongs_to :shop,
                   type: :uuid,
                   foreign_key: { to_table: shop_table, on_delete: :cascade },
                   null: false,
                   index: true

      # Product Catalogue Information
      t.string :title, null: false
      t.string :handle, null: false
      t.text   :description
      t.string :vendor
      t.string :product_type
      t.string :status, null: false, default: "draft"

      # Product-Level Aggregates
      t.integer :media_count
      t.integer :variant_count
      t.integer :total_inventory

      # Publishing
      t.datetime :published_at

      # Primary Product Image
      # Use a loose bigint pointer to prevent JSONL parsing order blocks.
      t.bigint :featured_image_id, index: true

      t.timestamps

      # Shop-scoped catalogue lookup.
      t.index [:shop_id, :handle],
              name: "idx_xe_shopify_products_shop_handle"

      # Compound multi-tenant lookup index matching Shopify ingress requirements.
      t.index [:shop_id, :id],
              unique: true,
              name: "index_#{table_name}_on_shop_id_and_id"
    end
  end

  private

  # Resolves the database target table directly from the Product model class.
  #
  # @return [String]
  def table_name
    @table_name ||= XEngine::Shopify::Product.table_name
  end

  # Resolves the fully namespaced physical table string value for the parent +Shop+ resource.
  #
  # @return [String]
  def shop_table
    @shop_table ||= XEngine::Shopify::Shop.table_name
  end

end
