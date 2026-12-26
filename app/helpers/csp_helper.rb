# frozen_string_literal: true

# For analytics snippets under the Content-Security-Policy; see HykuKnapsack::ContentSecurityPolicy.
module CspHelper
  # Allows the given HTML's inline scripts by hash, and Google's analytics hosts if asked.
  def csp_hashed(html = nil, google: false, &block)
    html = capture(&block) if block
    HykuKnapsack::ContentSecurityPolicy.allow_scripts(request, html)
    HykuKnapsack::ContentSecurityPolicy.allow_google(request) if google
    html
  end
end
