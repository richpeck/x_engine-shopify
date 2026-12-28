# :stopdoc:
################################################################
################################################################
##  ________  _______   ________ ___  ___  ________   ________  
## |\   __  \|\  ___ \ |\  _____\\  \|\  \|\   ___  \|\   ___ \ 
## \ \  \|\  \ \   __/|\ \  \__/\ \  \\\  \ \  \\ \  \ \  \_|\ \
##  \ \   _  _\ \  \_|/_\ \   __\\ \  \\\  \ \  \\ \  \ \  \ \\ \
##   \ \  \\  \\ \  \_|\ \ \  \_| \ \  \\\  \ \  \\ \  \ \  \_\\ \
##    \ \__\\ _\\ \_______\ \__\   \ \_______\ \__\\ \__\ \_______\
##     \|__|\|__| \|_______|\|__|    \|_______|\|__| \|__|\|_______|
##                                                                  
##  --
##  RPECK 24/06/2026 - Create Shopify Refunds Migration
##  Defines the schema for financial order rollbacks within XEngine.
################################################################
################################################################

# frozen_string_literal: true

# = Create Shopify Refunds Database Provisioner
#
# Implements the structural physical data layout for tracking financial order 
# rollbacks mapped down from the external Shopify platform environment (+XEngine::Shopify::Refund+).
#
# == Schema Layout Matrix
# [id]         Local UUID primary key.
# [shopify_id] Shopify GraphQL global identifier for the refund.
# [order_id]   Shopify GraphQL global identifier for the parent order.
# [note]       Text area capturing the operational reason given for the financial reversion.
# [value]      The precision-bound monetary decimal value returned to the customer.
# [created_at] Standard ActiveRecord timestamp.
# [updated_at] Standard ActiveRecord timestamp.
#
class CreateXEngineShopifyRefunds < XEngine::Core::Database::Migration

  # Executes schema generation transformations on the target database engine layer.
  #
  # @return [void]
  def up
    create_table table_name, **table_options do |t|

      # Shopify GraphQL global identifier for the refund
      t.string :shopify_id

      # Shopify GraphQL global identifier for the parent order
      t.belongs_to :order,
        type: :string,
        null: false,
        index: { name: "idx_xe_shopify_refunds_order" }

      # Core Ledger Metrics
      t.text    :note
      t.decimal :value, precision: 10, scale: 2, default: 0.00, null: false

      t.timestamps

      add_index table_name, :shopify_id,
        unique: true,
        name: "idx_xe_shopify_refunds_shopify_id"
    end
  end

  private

  # Resolves the database target table directly from the Refund model class.
  #
  # @return [String]
  def table_name
    @table_name ||= XEngine::Shopify::Refund.table_name
  end

  # Resolves the fully namespaced physical table string value for the parent +Order+ resource.
  #
  # @return [String]
  def order_table
    @order_table ||= XEngine::Shopify::Order.table_name
  end

end