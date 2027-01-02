# :stopdoc:
################################################################
################################################################
##   ________  ________  ________  ________  ___  ___  ________  ___          
##  |\   ____\|\   __  \|\   __  \|\   __  \|\  \|\  \|\   __  \|\  \         
##  \ \  \___|\ \  \|\  \ \  \|\  \ \  \|\  \ \  \\\  \ \  \|\  \ \  \        
##   \ \  \  __\ \   _  _\ \   __  \ \   ____\ \   __  \ \  \\\  \ \  \       
##    \ \  \|\  \ \  \\  \\ \  \ \  \ \  \___|\ \  \ \  \ \  \\\  \ \  \____  
##     \ \_______\ \__\\ _\\ \__\ \__\ \__\    \ \__\ \__\ \_____  \ \_______\
##      \|_______|\|__|\|__|\|__|\|__|\|__|     \|__|\|__|\|___| \__\|_______|
##                                                              \|__|                                                                          
##  --
##  RPECK 20/06/2026 - GraphQL Executable Concern
##  Provides a robust DSL for defining unified API endpoints and query schemas.
################################################################
################################################################
# :startdoc:

# frozen_string_literal: true

module XEngine
  module Shopify
    module Concerns
      # Provides a shared interface for executing Shopify GraphQL operations.
      #
      # Models including this concern must provide a +shop+ association
      # exposing a +graphql_client+.
      #
      module GraphQLExecutable
        extend ActiveSupport::Concern

        # Raised when Shopify returns GraphQL execution or mutation errors.
        #
        class ExecutionError < StandardError

          attr_reader :errors

          # Initializes an execution error from Shopify's error collection.
          #
          # @param errors [Array<Hash, String>] Shopify error details.
          #
          def initialize(errors)
            @errors = Array(errors)

            messages = @errors.map do |error|
              error.is_a?(Hash) ? error["message"] : error.to_s
            end

            super(messages.join("; "))
          end

        end

        private

        # Executes a GraphQL operation against the associated Shopify shop.
        #
        # @param query [String] GraphQL operation document.
        # @param variables [Hash] GraphQL operation variables.
        # @param result_key [String, nil] Expected mutation response key.
        # @return [Hash] GraphQL operation result.
        # @raise [ExecutionError] When Shopify reports execution or mutation errors.
        #
        def execute_graphql(query:, variables: {}, result_key: nil)
          response = shop.graphql_client.query(
            query: query,
            variables: variables
          )

          body = response.body

          if body["errors"].present?
            raise ExecutionError, body["errors"]
          end

          result = result_key ? body.dig("data", result_key) : body["data"]

          if result.blank?
            raise ExecutionError, ["Shopify returned an empty GraphQL response."]
          end

          if result.is_a?(Hash) && result["userErrors"].present?
            raise ExecutionError, result["userErrors"]
          end

          result
        end

      end
    end
  end
end
