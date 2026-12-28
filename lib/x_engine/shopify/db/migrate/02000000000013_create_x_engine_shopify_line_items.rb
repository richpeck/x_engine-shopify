# :stopdoc:
################################################################
################################################################
##  ___       ___  ________   _______           ___  _________  _______   _____ ______      
## |\  \     |\  \|\   ___  \|\  ___ \         |\  \|\___   ___\\  ___ \ |\   _ \  _   \    
## \ \  \    \ \  \ \  \\ \  \ \   __/|        \ \  \|___ \  \_\ \   __/|\ \  \\\__\ \  \   
##  \ \  \    \ \  \ \  \\ \  \ \  \_|/__       \ \  \   \ \  \ \ \  \_|/_\ \  \\|__| \  \  
##   \ \  \____\ \  \ \  \\ \  \ \  \_|\ \       \ \  \   \ \  \ \ \  \_|\ \ \  \    \ \  \ 
##    \ \_______\ \__\ \__\\ \__\ \_______\       \ \__\   \ \__\ \ \_______\ \__\    \ \__\
##     \|_______|\|__|\|__| \|__|\|_______|        \|__|    \|__|  \|_______|\|__|     \|__|  
##                                                                               
##  --
##  RPECK 24/06/2026 - Create Shopify Line Items Migration
##  Defines the schema for individual purchased product line metrics within XEngine.
################################################################
################################################################

# frozen_string_literal: true

# = Create Shopify Line Items Database Provisioner
#
# Generates the foundational transaction table schema to log variant breakdowns, quantities, SKUs,
# and specialized country of origin data blocks to sustain corporate accounting audits (+XEngine::Shopify::LineItem+).
#
# == Schema Layout Matrix
# [id]                Local UUID primary key.
# [shopify_id]        Shopify GraphQL global identifier for the line item.
# [order_id]           Shopify GraphQL global identifier for the parent order.
# [product_id]         Shopify GraphQL global identifier for the associated product.
# [product_variant_id] Shopify GraphQL global identifier for the associated variant.
# [title]             The descriptive text representation name of the line row item.
# [country_of_origin] Two-character ISO code tracking structural asset provenance fields.
# [quantity]          Integer tracking volume levels purchased inside the line allocation.
# [cost_price]        Decimal column tracking unit cost price.
# [unit_price]        Decimal column tracking unit pricing.
# [subtotal]          Decimal column tracking line subtotal.
# [discount_value]    Decimal column tracking applied discounts.
# [total_received]    Decimal column tracking total amount received.
# [created_at]        Standard ActiveRecord timestamp.
# [updated_at]        Standard ActiveRecord timestamp.
#
class CreateXEngineShopifyLineItems < XEngine::Core::Database::Migration

  # Executes schema generation transformations on the target database engine layer.
  #
  # @return [void]
  def up
    create_table table_name, **table_options do |t|

      # Shopify GraphQL global identifier for the line item
      t.string :shopify_id

      # Shopify GID relationships to the parent order, product and variant
      t.belongs_to :order,
        type: :string,
        null: false,
        index: { name: "idx_xe_shopify_line_items_order" }

      t.belongs_to :product,
        type: :string,
        index: { name: "idx_xe_shopify_line_items_product" }

      t.belongs_to :product_variant,
        type: :string,
        index: { name: "idx_xe_shopify_line_items_variant" }

      # String & Ingress Descriptors
      t.string  :title
      t.string  :country_of_origin, limit: 2
      t.integer :quantity

      # Precision Financial Metrics (10, 2 Scales)
      t.decimal :cost_price,     precision: 10, scale: 2
      t.decimal :unit_price,     precision: 10, scale: 2, null: false, default: 0.00
      t.decimal :subtotal,       precision: 10, scale: 2, null: false, default: 0.00
      t.decimal :discount_value, precision: 10, scale: 2, null: false, default: 0.00
      t.decimal :total_received, precision: 10, scale: 2

      t.timestamps

      t.index :shopify_id,
        unique: true,
        name: "idx_xe_shopify_line_items_shopify_id"
    end
  end

  private

  # Resolves the database target table directly from the LineItem model class.
  #
  # @return [String]
  def table_name
    @table_name ||= XEngine::Shopify::LineItem.table_name
  end

end