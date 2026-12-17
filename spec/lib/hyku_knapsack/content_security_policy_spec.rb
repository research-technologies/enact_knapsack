# frozen_string_literal: true

require 'rails_helper'

RSpec.describe HykuKnapsack::ContentSecurityPolicy do
  describe HykuKnapsack::ContentSecurityPolicy::TemplateNonce do
    let(:handler) do
      Class.new do
        def call(_template, source)
          source
        end
        prepend HykuKnapsack::ContentSecurityPolicy::TemplateNonce
      end.new
    end
    let(:noncer) { described_class::NONCED }

    def compile(source, format: :html, identifier: 'app/views/x.html.erb')
      handler.call(Struct.new(:format, :identifier).new(format, identifier), source)
    end

    it 'adds a nonce to inline scripts in the template' do
      expect(compile('<script>a()</script>')).to eq("#{noncer}>a()</script>")
      expect(compile('<script type="text/javascript">')).to eq("#{noncer} type=\"text/javascript\">")
    end

    it 'leaves alone scripts with a src or nonce, ERB tags, other formats and the analytics partials' do
      ['<script src="/a.js"></script>', '<script nonce="<%= n %>">', '<%= "<script>" %>', '<%# <script> %>', '<scripture>'].each do |source|
        expect(compile(source)).to eq(source)
      end
      expect(compile('<script>', format: :text)).to eq('<script>')
      expect(compile('<script>', identifier: 'app/views/shared/_ga4.html.erb')).to eq('<script>')
    end
  end

  it 'adds no nonce where there is no web request, such as in an email' do
    expect(described_class.nonce_attribute(Object.new)).to eq('')
  end
end
