# frozen_string_literal: true

module ApplicationControllerDecorator
  extend ActiveSupport::Concern

  prepended do
    # First, so that a refused sign-in gets the header too.
    prepend_before_action { use_secure_headers_override(:enact) }
    before_action :set_current_user
  end

  private

  def set_current_user
    HykuKnapsack::Current.user = current_user
  end
end

ApplicationController.prepend(ApplicationControllerDecorator)
