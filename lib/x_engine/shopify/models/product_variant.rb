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
## RPECK 18/01/2024 - ProductVariant object
## Allows us to allocate variant-specific information to a product
## --
## Ref: https://shopify.dev/docs/api/admin-graphql/2024-01/objects/ProductVariant
####################################
####################################

# frozen_string_literal: true

module XEngine
  module Shopify
    # = Shopify Product Variant Model
    #
    # Tracks distinct sellable stock-keeping items tied to parent configurations, managing 
    # granular pricing structures, unit cost evaluation thresholds, international country metadata, 
    # and warehouse inventory counts.
    #
    # == Lifecycle Integration
    # This resource states its field-level footprint definitions natively through the 
    # {XEngine::Shopify::HasGraphQLRepresentation} mixin. It runs strictly as an encapsulated 
    # child fragment template within upstream parent bulk operation contexts.
    #
    class ProductVariant < XEngine::Core::Model
      include XEngine::Shopify::HasGraphQLRepresentation

      # == GraphQL Layout Declarations
      # Defined strictly as a sub-selection block structure for nested pipeline arrays.
      expose_graphql do
        <<~GRAPHQL
          __typename
          id
          legacy_id: legacyResourceId
          title
          position
          price
          sku
          barcode
          created_at: createdAt
          product_id: product {
            id
          }
          inventory_policy: inventoryPolicy
          inventory_quantity: inventoryQuantity
          selectedOptions {
            name
            value
          }
          media(first: 250) {
            edges {
              node {
                #{XEngine::Shopify::ProductMedia.graphql_query}
              }
            }
          }
          inventoryItem {
            country_of_origin: countryCodeOfOrigin
            cost_price: unitCost {
              amount
            }
          }
          created_at: createdAt
        GRAPHQL
      end

      # == Associations
      belongs_to :product,
                 class_name: "XEngine::Shopify::Product",
                 primary_key: :shopify_id,
                 foreign_key: :product_id,
                 inverse_of: :variants

      belongs_to :featured_image,
                 class_name: "XEngine::Shopify::ProductMedia",
                 primary_key: :shopify_id,
                 foreign_key: :featured_media_id,
                 optional: true

      has_one :shop, through: :product, class_name: "XEngine::Shopify::Shop"

      has_many :metafields,
               as: :objectable,
               class_name: "XEngine::Shopify::Metafield",
               primary_key: :shopify_id,
               dependent: :destroy

      has_many :options,
               class_name: "XEngine::Shopify::VariantOption",
               foreign_key: :product_variant_id,
               primary_key: :shopify_id,
               dependent: :destroy,
               inverse_of: :variant
      has_many :line_items,
               class_name: "XEngine::Shopify::LineItem",
               foreign_key: :product_variant_id,
               primary_key: :shopify_id,
               inverse_of: :variant

      has_many :orders, class_name: "XEngine::Shopify::Order", through: :line_items

      # Direct polymorphic media association scoped to ProductVariant records.
      has_many :product_media,
               as: :mediable,
               class_name: "XEngine::Shopify::ProductMedia",
               primary_key: :shopify_id,
               dependent: :destroy

      # == Delegations
      delegate :shop, :shop_id, to: :product, allow_nil: true
      delegate :url, to: :featured_image, prefix: true, allow_nil: true
    end
  end
end
