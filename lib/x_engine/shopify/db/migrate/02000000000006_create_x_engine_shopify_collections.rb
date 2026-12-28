# :stopdoc:
################################################################
################################################################
##  ________  ________  ___       ___       _______   ________ _________  ___  ________  ________      
## |\\   ____\\|\\   __  \\|\\  \\     |\\  \\     |\\  ___ \\ |\\   ____\\\\___   ___\\\\  \\|\\   __  \\|\\   ___  \\    
## \\ \\  \\___|\\ \\  \\|\\  \\ \\  \\    \\ \\  \\    \\ \\   __/|\\ \\  \\___\\|___ \\  \\_\\ \\  \\ \\  \\|\\  \\ \\  \\\\ \\  \\   
##  \\ \\  \\    \\ \\  \\\\\\  \\ \\  \\    \\ \\  \\    \\ \\  \\_|/_\\ \\  \\       \\ \\  \\ \\ \\  \\ \\  \\\\\\  \\ \\  \\\\ \\  \\  
##   \\ \\  \\____\\ \\  \\\\\\  \\ \\  \\____\\ \\  \\____\\ \\  \\_|\\ \\ \\  \\____   \\ \\  \\ \\ \\  \\ \\  \\\\\\  \\ \\  \\\\ \\  \\ 
##    \\ \\_______\\ \\_______\\ \\_______\\ \\_______\\ \\_______\\ \\_______\\  \\ \\__\\ \\ \\__\\ \\_______\\ \\__\\\\ \\__\\
##     \\|_______|\\|_______|\\|_______|\\|_______|\\|_______|\\|_______|   \\|__|  \\|__|\\|_______|\\|__| \\|__|       
##                                                                                                      
## --
## RPECK 18/01/2024 - Collections datatable
## Re-architected mapping suite handling fully hydrated Shopify Collection payloads.
## --
## Ref: https://shopify.dev/docs/api/admin-graphql/2026-04/objects/Collection
################################################################
################################################################

# frozen_string_literal: true

# = Shopify Collection Database Provisioner
#
# Generates the multi-tenant tracking schema required to store, manage, and query
# automated or manual product collections synchronized from the Shopify Admin API layer (+XEngine::Shopify::Collection+).
#
# == Schema Layout Matrix
# [id]             Locally generated UUID primary key.
# [shop_id]        The reference link matching the owner store model.
# [shopify_id]     The immutable Shopify Global ID used by related resources.
# [title]          The presentation title name text string for the resource.
# [handle]         String slug used for URL building and SEO routing lookups.
# [body_html]      The raw description rich-text content payload string container.
# [sort_order]     The default collection layout arrangement token string (e.g., <tt>"alpha-asc"</tt>).
# [products_count] Cached calculation counter tracking total assigned child products.
# [image_id]       Shopify Global ID referencing the collection's primary media asset.
# [created_at]     Standard ActiveRecord timestamp.
# [updated_at]     Standard ActiveRecord timestamp.
#
class CreateXEngineShopifyCollections < XEngine::Core::Database::Migration

  # Executes schema generation transformations on the target database engine layer.
  #
  # @return [void]
  def up
    # Use a local UUID primary key; Shopify relationships use the external GID stored in shopify_id.
    create_table table_name, **table_options do |t|
      
      t.belongs_to :shop, type: :uuid, foreign_key: { to_table: shop_table, on_delete: :cascade }, null: false, index: true

      # Shopify identity
      t.string :shopify_id, null: true

      # Core Text & Descriptive Attributes
      t.string  :title, null: false
      t.string  :handle, null: false, index: true
      t.text    :body_html
      t.string  :sort_order

      # Aggregations & Counters
      t.integer :products_count, default: 0, null: false
      
      # Shopify GID for the collection's primary media asset
      t.string :image_id, null: true, index: true

      t.timestamps 

      # Shopify GIDs are unique within a tenant and serve as relationship keys for other resources.
      t.index [:shop_id, :shopify_id], unique: true, name: "index_#{table_name}_on_shop_id_and_shopify_id"

    end
  end

  private

  # Resolves the database target table directly from the Collection model class.
  #
  # @return [String]
  def table_name
    @table_name ||= XEngine::Shopify::Collection.table_name
  end

  # Resolves the fully namespaced physical table string value for the parent +Shop+ resource.
  # @return [String]
  def shop_table
    @shop_table ||= XEngine::Shopify::Shop.table_name
  end
  
end