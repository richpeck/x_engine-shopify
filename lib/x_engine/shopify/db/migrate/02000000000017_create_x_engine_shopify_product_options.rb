# :stopdoc:
################################################################
################################################################
##   ________  ________  _________  ___  ________  ________   
##  |\   __  \|\   __  \|\___   ___\\  \|\   __  \|\   ___  \  
##  \ \  \|\  \ \  \|\  \|___ \  \_\ \  \ \  \|\  \ \  \\ \  \ 
##   \ \  \\\  \ \   ____\   \ \  \ \ \  \ \  \\\  \ \  \\ \  \
##    \ \  \\\  \ \  \___|    \ \  \ \ \  \ \  \\\  \ \  \\ \  \
##     \ \_______\ \__\        \ \__\ \ \__\ \_______\ \__\\ \__\
##      \|_______|\|__|         \|__|  \|__|\|_______|\|__| \|__|
##                                                              
## --
##  RPECK 09/07/2026 - Create Shopify Product Options Migration
##  Defines the schema for recording variant matrix option keys, positions, and display metadata.
################################################################
################################################################

# frozen_string_literal: true

# = Create Shopify Product Options Database Provisioner
#
# Generates the physical relation map table used to inventory product variant options,
# display positioning metrics, and option labels (+XEngine::Shopify::ProductOption+).
#
# == Schema Layout Matrix
# [id]             Local UUID primary key.
# [shopify_id]     The full Shopify GraphQL GID for this option.
# [product_id]     The full Shopify GraphQL GID of the parent product.
# [shop_id]        The optional local UUID reference to the owner shop context.
# [name]           The attribute label for the option matrix (e.g., Size, Color).
# [position]       Integer index position for UI ordering and payload alignment.
# [created_at]     Standard ActiveRecord timestamp.
# [updated_at]     Standard ActiveRecord timestamp.
#
class CreateXEngineShopifyProductOptions < XEngine::Core::Database::Migration

  # Executes schema generation transformations on the target database engine layer.
  #
  # @return [void]
  def up
    create_table table_name, **table_options do |t|

      # Shopify GraphQL resource identifier (full GID)
      t.string :shopify_id
      t.index :shopify_id, unique: true, name: "idx_xe_shopify_product_options_shopify_id"

      # Strict relationship binding to the parent product record (full Shopify GID)
      t.belongs_to :product,
                   type: :string,
                   null: false,
                   index: { name: "idx_xe_shopify_product_options_product" }

      # Optional relationship binding to the shop context
      t.belongs_to :shop,
                   type: :uuid,
                   foreign_key: { to_table: shop_table, on_delete: :nullify },
                   null: true,
                   index: true

      # Option Attributes & Display Positioning
      t.string  :name,     null: false
      t.integer :position, null: false, default: 1
      t.index [:product_id, :position]

      t.timestamps
    end
  end

  private

  # Resolves the database target table directly from the ProductOption model class.
  #
  # @return [String]
  def table_name
    @table_name ||= XEngine::Shopify::ProductOption.table_name
  end

  # Resolves the fully namespaced physical table string value for the companion Shop resource.
  #
  # @return [String]
  def shop_table
    @shop_table ||= XEngine::Shopify::Shop.table_name
  end

end