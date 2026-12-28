# :stopdoc:
################################################################
################################################################
##   ________  ________  ________  ________  ___  ___  ________ _________        ________  ________  ___       ___       _______   ________ _________  ___  ________  ________   ________      
##  |\   __  \|\   __  \|\   __  \|\   ___ \|\  \|\  \|\   ____\\___   ___\     |\   ____\|\   __  \|\  \     |\  \     |\  ___ \ |\   ____\\___   ___\\  \|\   __  \|\   ___  \|\   ____\     
##  \ \  \|\  \ \  \|\  \ \  \|\  \ \  \_|\ \ \  \\\  \ \  \___\|___ \  \_|     \ \  \___|\ \  \|\  \ \  \    \ \  \    \ \   __/|\ \  \___\|___ \  \_\ \  \ \  \|\  \ \  \\ \  \ \  \___|_    
##   \ \   ____\ \   _  _\ \  \\\  \ \  \ \\ \ \  \\\  \ \  \       \ \  \       \ \  \    \ \  \\\  \ \  \    \ \  \    \ \  \_|/_\ \  \       \ \  \ \ \  \ \  \\\  \ \  \\ \  \ \_____  \   
##    \ \  \___|\ \  \\  \\ \  \\\  \ \  \_\\ \ \  \\\  \ \  \____   \ \  \       \ \  \____\ \  \\\  \ \  \____\ \  \____\ \  \_|\ \ \  \____   \ \  \ \ \  \ \  \\\  \ \  \\ \  \|____|\  \  
##     \ \__\    \ \__\\ _\\ \_______\ \_______\ \_______\ \_______\  \ \__\       \ \_______\ \_______\ \_______\ \_______\ \_______\ \_______\  \ \__\ \ \__\ \_______\ \__\\ \__\____\_\  \ 
##      \|__|     \|__|\|__|\|_______|\|_______|\|_______|\|_______|   \|__|        \|_______|\|_______|\|_______|\|_______|\|_______|\|_______|   \|__|  \|__|\|_______|\|__| \|__|\_________\
##                                                                                                                                                                                 \|_________|                                                                                         
## --
## RPECK 17/06/2026 - Products Collections Join Table
## Defines the relational HABTM bridge layout table mapping products to collections within XEngine.
################################################################
################################################################

# frozen_string_literal: true

# = Create Shopify Product Collections Database Provisioner
#
# Generates the physical join relation table connecting product models to their corresponding
# collection definitions (+XEngine::Shopify::ProductCollection+).
#
# == Schema Layout Matrix
# [id]            Locally generated UUID primary key for the join record.
# [product_id]    Shopify Global ID referencing the parent product.
# [collection_id] Shopify Global ID referencing the parent collection.
# [shop_id]       Optional foreign reference binding to the owner shop context.
# [position]      Optional position/order integer for product placement within the collection.
# [created_at]    Standard ActiveRecord timestamp.
# [updated_at]    Standard ActiveRecord timestamp.
#
class CreateXEngineShopifyProductCollections < XEngine::Core::Database::Migration

  # Executes schema generation transformations on the target database engine layer.
  #
  # @return [void]
  def up
    create_table table_name, **table_options do |t|

      # Shopify GID relationship to the parent product
      t.string :product_id, null: false, index: true

      # Shopify GID relationship to the parent collection
      t.string :collection_id, null: false, index: true

      # Optional reference to the local shop context
      t.belongs_to :shop,
                   type: :uuid,
                   foreign_key: { to_table: shop_table, on_delete: :nullify },
                   null: true,
                   index: true

      # Product display ordering within the collection
      t.integer :position, null: true

      t.timestamps
    end

    # Shopify GIDs are globally unique; the pair identifies a membership.
    add_index table_name, [:collection_id, :product_id],
              unique: true,
              name: 'idx_shopify_product_collections_uniqueness'

    # Compound index for fast collection position lookups
    add_index table_name, [:collection_id, :position]
  end

  private

  # Resolves the database target table directly from the ProductCollection model class.
  #
  # @return [String]
  def table_name
    @table_name ||= XEngine::Shopify::ProductCollection.table_name
  end

  # Resolves the physical table string value for the companion Shop resource.
  # @return [String]
  def shop_table
    @shop_table ||= XEngine::Shopify::Shop.table_name
  end

end