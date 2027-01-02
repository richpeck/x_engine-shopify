# :stopdoc:
################################################################
################################################################
##   _______   ___      ___ _______   ________   _________   
##  |\  ___ \ |\  \    /  /|\  ___ \ |\   ___  \|\___   ___\ 
##  \ \   __/|\ \  \  /  / | \   __/|\ \  \\ \  \|___ \  \_| 
##   \ \  \_|/_\ \  \/  / / \ \  \_|/_\ \  \\ \  \   \ \  \  
##    \ \  \_|\ \ \    / /   \ \  \_|\ \ \  \\ \  \   \ \  \ 
##     \ \_______\ \__/ /     \ \_______\ \__\\ \__\   \ \__\
##      \|_______|\|__|/       \|_______|\|__| \|__|    \|__|
##  --
##  RPECK 02/01/2027 - Shopify Event Subscription Model
##  Manages multi-tenant Event subscription configurations
################################################################
################################################################
# :startdoc:

# frozen_string_literal: true

module XEngine
  module Shopify
    # = Shopify Event Subscription Model
    #
    # Stores the configuration for an Event subscription registered with Shopify.
    # Each subscription belongs to a single Shopify store and is identified remotely
    # by its locally assigned +handle+.
    #
    # Shopify's Event Subscriptions GraphQL API manages remote registration.
    # The +query+ attribute defines the resource representation Shopify delivers.
    #
    class EventSubscription < XEngine::Core::Model
      belongs_to :shop,
                 foreign_key: :shop_id,
                 class_name: "XEngine::Shopify::Shop",
                 inverse_of: :event_subscriptions

      validates :handle,
                presence: true,
                uniqueness: { scope: :shop_id }

      validates :topic, :uri, presence: true
    end
  end
end
