# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Content-Security-Policy', type: :request, singletenant: true, clean: true do
  def policy
    header = response.headers['Content-Security-Policy-Report-Only'] || response.headers['Content-Security-Policy']
    header.split('; ').to_h { |directive| directive.split(' ', 2) }
  end

  def policy_nonce
    policy['script-src'][/'nonce-([^']+)'/, 1]
  end

  it 'gives visitors a policy the MDN Observatory passes' do
    get root_path

    expect(policy['default-src']).to eq("'self'")
    expect(policy['object-src']).to eq("'none'")
    expect(policy['script-src']).to match(/\A'self' 'nonce-[^']+'\z/)
    expect(policy['script-src-attr']).to eq("'none'")
    expect(response.headers['Referrer-Policy']).to eq('strict-origin-when-cross-origin')
  end

  it 'leaves out form-action, which would block single sign-on' do
    get root_path

    expect(policy).not_to have_key('form-action')
  end

  it 'still sends the policy when basic authentication is refused' do
    allow_any_instance_of(ApplicationController).to receive(:authenticate_if_needed, &:request_http_basic_authentication)
    get root_path

    expect(response).to have_http_status(:unauthorized)
    expect(policy['default-src']).to eq("'self'")
    expect(response.headers['Referrer-Policy']).to eq('strict-origin-when-cross-origin')
  end

  it 'leaves the IIIF viewer pages alone, as their inline scripts have no nonce' do
    get '/clover/clover.html'

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('clover-viewer')
    expect(response.headers.keys.grep(/content-security-policy/i)).to be_empty
  end

  describe 'the nonce' do
    let(:page_nonce) { SecureRandom.base64(16) }

    it 'is new for each page load' do
      nonces = Array.new(2) { get(root_path) && policy_nonce }

      expect(nonces.uniq.size).to eq(2)
    end

    it 'is kept for a Turbolinks visit' do
      get root_path, headers: { 'X-CSP-Nonce' => page_nonce }

      expect(policy_nonce).to eq(page_nonce)
    end

    it 'ignores a malformed one' do
      get root_path, headers: { 'X-CSP-Nonce' => "x' https://evil.example '" }

      expect(policy['script-src']).not_to include('evil')
    end
  end

  context 'when signed in' do
    before do
      FactoryBot.create(:admin_group)
      FactoryBot.create(:registered_group)
      login_as(FactoryBot.create(:admin), scope: :user)
    end

    it 'allows the uploader and onclick attributes, and nonces every inline script' do
      get '/admin/appearance'

      expect(policy['script-src']).to include("'unsafe-eval'")
      expect(policy['script-src-attr']).to eq("'unsafe-inline'")
      inline = Nokogiri::HTML(response.body).css('script:not([src])').reject { |script| script['type'].to_s.match?(/json|tmpl/) }
      expect(inline).not_to be_empty
      expect(inline.map { |script| script['nonce'] }.uniq).to eq([policy_nonce])
    end
  end

  context 'when the tenant uses Tag Manager' do
    before { allow_any_instance_of(Account).to receive(:gtm_id).and_return('GTM-ABC1234') }

    it 'allows the snippet by hash, and the Google hosts' do
      get root_path

      snippet = Nokogiri::HTML(response.body).css('head script').find { |script| script.text.include?('GTM-ABC1234') }
      expect(snippet['nonce']).to be_nil
      expect(policy['script-src']).to include("'sha256-#{Digest::SHA256.base64digest(snippet.text)}'")
      expect(policy['script-src']).to include('https://*.googletagmanager.com')
      expect(policy['connect-src']).to include('https://*.google-analytics.com')
    end
  end
end
