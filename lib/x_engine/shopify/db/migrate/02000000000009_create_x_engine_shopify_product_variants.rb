# :stopdoc:
####################################
####################################
##  ___      ___ ________  ________  ___  ________  ________   _________   
## |\  \    /  /|\   __  \|\   __  \|\  \|\   __  \|\   ___  \|\___   ___\ 
## \ \  \  /  / | \  \|\  \ \  \|\  \ \  \ \  \|\  \ \  \\ \  \|___ \  \_| 
##  \ \  \/  / / \ \   __  \ \   _  _\ \  \ \   __  \ \  \\ \  \   \ \  \  
##   \ \    / /   \ \  \ \  \ \  \\  \\ \  \ \  \ \  \ \  \\ \  \   \ \  \ 
##    \ \__/ /     \ \__\ \__\ \__\\ _\\ \__\ \__\ \__\ \__\\ \__\   \ \__\
##     \|__|/       \|__|\|__|\|__|\|__|\|__|\|__|\|__|\|__| \|__|    \|__|
##
##  --                                                                  
##  RPECK 06/06/2026 - Shopify Product Variant Migration
##  Defines the schema for product variant items within XEngine.
####################################
####################################


# frozen_string_literal: true

# = Shopify Product Variant Database Provisioner
#
# Generates the schema required to store, manage, and query distinct sellable
# stock-keeping items synchronized from the Shopify Admin API layer
# (+XEngine::Shopify::ProductVariant+).
#
# ProductVariant belongs to Product and inherits its shop ownership through
# the parent product association.
#
# == Schema Layout Matrix
# [id]                 Bigint primary key matching the naked numeric Shopify GID.
# [product_id]         Foreign key bigint reference matching the parent product.
# [title]              Variant title describing its specific option combination.
# [sku]                Stock keeping unit alphanumeric identifier.
# [barcode]            Product barcode identifier.
# [position]           Merchant-defined variant display ordering.
# [price]              Explicit variant selling price.
# [compare_at_price]   Original or comparison price displayed against the selling price.
# [cost_price]         Unit operational production expense cost.
# [inventory_policy]   Shopify out-of-stock treatment policy.
# [tracks_inventory]   Indicates whether inventory is actively tracked.
# [inventory_quantity] Current inventory quantity recorded for the variant.
# [country_of_origin]  Standardized ISO territory code for customs declarations.
# [featured_media_id]  Loose bigint pointer to the associated variant media asset.
# [created_at]         Standard ActiveRecord timestamp.
# [updated_at]         Standard ActiveRecord timestamp.
#
class CreateXEngineShopifyProductVariants < XEngine::Core::Database::Migration

  # Executes schema generation transformations on the target database engine layer.
  #
  # @return [void]
  def up
    # Allocate bigint to id column to override the global UUID default strategy.
    # Ensures we are able to use the numeric GID from Shopify as the naked table primary key identifier.
    localized_options = table_options.merge(id: :bigint, default: nil)

    create_table table_name, **localized_options do |t|

      # Parent Product Association
      t.belongs_to :product,
                   type: :bigint,
                   foreign_key: { to_table: product_table, on_delete: :cascade },
                   null: false,
                   index: true

      # Variant Identification Parameters
      t.string  :title, null: false
      t.string  :sku
      t.string  :barcode
      t.integer :position, null: false, default: 0

      # Pricing & Cost Sizing Metrics
      t.decimal :price,            precision: 10, scale: 2, null: false
      t.decimal :compare_at_price, precision: 10, scale: 2
      t.decimal :cost_price,       precision: 10, scale: 2

      # Inventory Configurations
      t.string  :inventory_policy
      t.boolean :tracks_inventory, null: false, default: false
      t.integer :inventory_quantity, null: false, default: 0

      # Customs & Product Origin
      t.string :country_of_origin

      # Media Pointer
      # Use a loose bigint pointer instead of foreign_key: true to prevent JSONL parsing order blocks.
      t.bigint :featured_media_id, index: true

      t.timestamps

      # SKU lookup.
      t.index :sku, name: "idx_xe_shopify_variants_sku"

      # Shopify Product GID lookup.
      t.index :product_id,
              name: "idx_xe_shopify_variants_product"

    end
  end

  private

  # Resolves the database target table directly from the ProductVariant model class.
  #
  # @return [String]
  def table_name
    @table_name ||= XEngine::Shopify::ProductVariant.table_name
  end

  # Resolves the fully namespaced physical table string value for the parent +Product+ resource.
  #
  # @return [String]
  def product_table
    @product_table ||= XEngine::Shopify::Product.table_name
  end

end
