# frozen_string_literal: true

# Sends a Content-Security-Policy, which Hyku leaves off (its secure_headers initializer opts out;
# this uses Rails' own support instead). Request-dependent parts are in
# HykuKnapsack::ContentSecurityPolicy.
#
# CONTENT_SECURITY_POLICY sets the mode:
#   report_only (default) - blocks nothing; browsers log what would be blocked
#   enforce               - blocks. The MDN Observatory only passes a site in this mode
#   off
#
# CONTENT_SECURITY_POLICY_REPORT_URI optionally names somewhere for browsers to send violations.
require 'hyku_knapsack/content_security_policy'

mode = ENV.fetch('CONTENT_SECURITY_POLICY', 'report_only')
raise ArgumentError, "Unknown CONTENT_SECURITY_POLICY: #{mode}" unless %w[report_only enforce off].include?(mode)

unless mode == 'off'
  csp = HykuKnapsack::ContentSecurityPolicy

  Rails.application.configure do
    config.content_security_policy do |policy|
      policy.default_src :self
      policy.base_uri :self
      policy.object_src :none
      policy.frame_ancestors :self
      policy.script_src(-> { csp.script_sources(self) })
      policy.script_src_attr(-> { csp.script_attr_sources(self) })
      # Inline styles are all over Hyrax, and tenants' own CSS is inline too.
      policy.style_src :self, :unsafe_inline, 'https://fonts.googleapis.com'
      policy.font_src :self, :data, 'https://fonts.gstatic.com'
      # Page text and descriptions can show images from anywhere.
      policy.img_src :self, :data, :blob, :https
      policy.media_src :self, :blob
      policy.worker_src :self, :blob
      policy.connect_src(-> { csp.connect_sources(self) })
      policy.frame_src(-> { csp.frame_sources(self) })
      # No form-action: signing in posts a form that redirects to the tenant's identity provider,
      # often through other hosts, and browsers apply form-action to each redirect.
      policy.report_uri ENV['CONTENT_SECURITY_POLICY_REPORT_URI'] if ENV['CONTENT_SECURITY_POLICY_REPORT_URI'].present?
    end

    config.content_security_policy_nonce_generator = csp.method(:nonce)
    # Not style-src: a nonce there would switch off unsafe-inline.
    config.content_security_policy_nonce_directives = %w[script-src]
    config.content_security_policy_report_only = mode == 'report_only'
  end

  ActiveSupport.on_load(:action_view) { ActionView::Template::Handlers::ERB.prepend(csp::TemplateNonce) }
end

# Hyku's origin-when-cross-origin also sends the origin from https to http. secure_headers only lets
# its default be set once, so this is a named override, applied in ApplicationControllerDecorator.
# Checked first because the engine loads this file twice.
unless SecureHeaders::Configuration.overrides(:enact)
  SecureHeaders::Configuration.override(:enact) do |config|
    config.referrer_policy = 'strict-origin-when-cross-origin'
  end
end
