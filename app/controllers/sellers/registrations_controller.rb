# frozen_string_literal: true

module Sellers
  class RegistrationsController < Devise::RegistrationsController
    include PreRegistrationGated
  end
end
