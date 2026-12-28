# :stopdoc:
################################################################
################################################################
##   ________  ________  ________  _______   ________          _________  ________  ________  ________   ________  ________  ________ _________  ___  ________  ________      
##  |\   __  \|\   __  \|\   ___ \|\  ___ \ |\   __  \        |\___   ___\\   __  \|\   __  \|\   ___  \|\   ____\|\   __  \|\   ____\\___   ___\\  \|\   __  \|\   ___  \    
##  \ \  \|\  \ \  \|\  \ \  \_|\ \ \   __/|\ \  \|\  \       \|___ \  \_\ \  \|\  \ \  \|\  \ \  \\ \  \ \  \___|\ \  \|\  \ \  \___\|___ \  \_\ \  \ \  \|\  \ \  \\ \  \   
##   \ \  \\\  \ \   _  _\ \  \ \\ \ \  \_|/_\ \   _  _\           \ \  \ \ \   _  _\ \   __  \ \  \\ \  \ \_____  \ \   __  \ \  \       \ \  \ \ \  \ \  \\\  \ \  \\ \  \  
##    \ \  \\\  \ \  \\  \\ \  \_\\ \ \  \_|\ \ \  \\  \|           \ \  \ \ \  \\  \\ \  \ \  \ \  \\ \  \|____|\  \ \  \ \  \ \  \____   \ \  \ \ \  \ \  \\\  \ \  \\ \  \ 
##     \ \_______\ \__\\ _\\ \_______\ \_______\ \__\\ _\            \ \__\ \ \__\\ _\\ \__\ \__\ \__\\ \__\____\_\  \ \__\ \__\ \_______\  \ \__\ \ \__\ \_______\ \__\\ \__\
##      \|_______|\|__|\|__|\|_______|\|_______|\|__|\|__|            \|__|  \|__|\|__|\|__|\|__|\|__| \|__|\_________\|__|\|__|\|_______|   \|__|  \|__|\|_______|\|__| \|__|
##                                                                                                         \|_________|                                                              
##                                                                                                                                                 
##  --
##  RPECK 09/07/2026 - Create Shopify Order Transactions Migration
##  Defines the schema for recording transactional audits, gateways, and monetary processing steps.
################################################################
################################################################

# frozen_string_literal: true

# = Create Shopify Order Transactions Database Provisioner
#
# Generates the physical relation map table used to inventory transaction processing rounds,
# gateway tracking references, processing fees, and financial settlement states (+XEngine::Shopify::OrderTransaction+).
#
# == Schema Layout Matrix
# [id]             Local UUID primary key.
# [shopify_id]     The full Shopify GraphQL GID for this transaction.
# [order_id]       The full Shopify GraphQL GID of the parent order.
# [kind]           The type of transaction (e.g., authorization, capture, sale, void, refund).
# [status]         The processing status state of the transaction.
# [gateway]        The payment gateway name used to process the transaction.
# [transaction_id] External gateway transaction identifier token.
# [amount]         Monetary value processed in the transaction.
# [fee]            Gateway processing fee amount.
# [created_at]     Standard ActiveRecord timestamp.
# [updated_at]     Standard ActiveRecord timestamp.
#
class CreateXEngineShopifyOrderTransactions < XEngine::Core::Database::Migration

  # Executes schema generation transformations on the target database engine layer.
  #
  # @return [void]
  def up
    create_table table_name, **table_options do |t|

      # Shopify resource identity
      t.string :shopify_id
      t.index :shopify_id, unique: true, name: "idx_xe_shopify_order_transactions_shopify_id"

      # Relationship to the parent order through its Shopify GraphQL GID
      t.belongs_to :order,
                   type: :string,
                   null: false,
                   index: { name: "idx_xe_shopify_order_transactions_order" }

      # Processing Context & Gateway Mappings
      t.string :kind
      t.string :status
      t.string :gateway

      # Financial Values
      t.decimal :amount, precision: 10, scale: 2, default: 0.00, null: false
      t.decimal :fee,    precision: 10, scale: 2, default: 0.00, null: false

      t.timestamps
    end
  end

  private

  # Resolves the database target table directly from the OrderTransaction model class.
  #
  # @return [String]
  def table_name
    @table_name ||= XEngine::Shopify::OrderTransaction.table_name
  end


end