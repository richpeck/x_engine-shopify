# :stopdoc:
################################################################
################################################################
##  ________  ___  ___  ___       ___  __              ________  ________  _______   ________  ________  _________  ___  ________  ________      
## |\   __  \|\  \|\  \|\  \     |\  \|\  \           |\   __  \|\   __  \|\  ___ \ |\   __  \|\   __  \|\___   ___\\  \|\   __  \|\   ___  \    
## \ \  \|\ /\ \  \\\  \ \  \    \ \  \/  /|_         \ \  \|\  \ \  \|\  \ \  \__ /|\ \  \|\ \ \  \|\  \|___ \  \_\ \  \ \  \|\  \ \  \\ \  \   
##  \ \   __  \ \  \\\  \ \  \    \ \   ___  \         \ \  \\\  \ \   ____\ \  \_|/_\ \  _  __\ \  .__  \   \ \  \ \ \  \ \  \\\  \ \  \\ \  \  
##   \ \  \|\  \ \  \\\  \ \  \____\ \  \\ \  \         \ \  \\\  \ \  \___|\ \  \_|\ \ \  \\  \\ \  \ \  \   \ \  \ \ \  \ \  \\\  \ \  \\ \  \ 
##    \ \_______\ \_______\ \_______\ \__\\ \__\         \ \_______\ \__\    \ \_______\ \__\\ _\\ \__\ \__\   \ \__\ \ \__\ \_______\ \__\\ \__\
##     \|_______|\|_______|\|_______|\|__| \|__|          \|_______|\|__|     \|_______|\|__|\|__|\|__|\|__|    \|__|  \|__|\|_______|\|__| \|__|
##                                                                                                                                            
## --
##  RPECK 24/01/2024 - Shopify Bulk Operation Management
##  Gives us the ability to tie an import to a bulk operation
##  Ref: https://shopify.dev/docs/api/admin-graphql/latest/objects/bulkoperation
################################################################
################################################################
# :stopdoc:

# frozen_string_literal: true

module XEngine
  module Shopify
    # = Shopify Bulk Operation Model
    #
    # Tracks asynchronous GraphQL bulk data operations initiated against Shopify's cloud
    # infrastructure. The complete GraphQL query is supplied by the frontend and stored
    # locally. This model manages submission, execution tracking and retrieval of the
    # resulting JSONL payload.
    #
    # == Key Responsibilities
    # 1. *Query Storage:* Stores the complete frontend-defined GraphQL query.
    # 2. *Execution:* Submits the stored query to Shopify.
    # 3. *Tracking:* Records the returned Shopify ID and execution status.
    # 4. *Retrieval:* Downloads the resulting JSONL payload for local processing.
    #
    # == Example Usage
    #    bulk_op = shop.bulk_operations.build(
    #      query: graphql_query
    #    )
    #    bulk_op.run
    #
    class BulkOperation < XEngine::Core::Model

      include XEngine::Shopify::Concerns::GraphQLExecutable

      # ---
      # :section: Associations
      # ---

      # The parent store tenant owning the execution context for this bulk operation.
      belongs_to :shop,
                 class_name: "XEngine::Shopify::Shop",
                 foreign_key: :shop_id,
                 inverse_of: :bulk_operations

      # ---
      # :section: Validations
      # ---

      validates :shop, presence: true
      validates :query, presence: true

      # ---
      # :section: Class Attributes
      # ---

      RUN_MUTATION = <<~GRAPHQL
        mutation BulkOperationRunQuery($query: String!) {
          bulkOperationRunQuery(query: $query) {
            bulkOperation {
              id
              status
            }
            userErrors {
              field
              message
            }
          }
        }
      GRAPHQL

      # ---
      # :section: Instance Methods
      # ---

      # Submits the stored GraphQL query to Shopify as a bulk operation.
      #
      # @return [Boolean] Whether Shopify accepted the operation.
      #
      def run
        raise XEngine::Shopify::Concerns::GraphQLExecutable::ExecutionError,
              ["Bulk operation has already been submitted."] if shopify_id.present?

        raise ActiveRecord::RecordInvalid, self unless valid?

        result = execute_graphql(
          query: RUN_MUTATION,
          variables: { query: query },
          result_key: "bulkOperationRunQuery"
        )

        operation = result["bulkOperation"]

        if operation.blank?
          raise XEngine::Shopify::Concerns::GraphQLExecutable::ExecutionError,
                ["Shopify returned no bulk operation."]
        end

        update!(
          shopify_id: operation["id"],
          status: operation["status"],
          error_code: nil,
          error_message: nil
        )

        true
      end

      # Indicates whether the Shopify bulk operation has completed successfully.
      #
      # @return [Boolean]
      #
      def completed?
        status.to_s.downcase == "completed"
      end

      # Checks whether the remote JSONL download URL has expired.
      #
      # Shopify bulk operation download URLs are ephemeral and expire strictly
      # seven days after completion.
      #
      # @return [Boolean]
      #
      def url_expired?
        return true if url.blank?

        timestamp = completed_at || updated_at || created_at
        timestamp.blank? || timestamp < 7.days.ago
      end

    end
  end
end
