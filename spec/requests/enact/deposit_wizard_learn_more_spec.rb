# frozen_string_literal: true

require 'rails_helper'

# The "Learn more" links under the path cards on the guided deposit's first two pages.
RSpec.describe 'Deposit wizard "Learn more" links', type: :request, singletenant: true, clean: true do
  let(:admin) { FactoryBot.create(:admin) }

  before do
    FactoryBot.create(:admin_group)
    FactoryBot.create(:registered_group)
    allow(Flipflop).to receive(:enable_guided_deposit?).and_return(true)
    login_as(admin, scope: :user)
  end

  def learn_more_links
    Nokogiri::HTML(response.body).css('a.deposit-wizard__learn-more')
  end

  # [path, section] for each link; Hyrax adds its locale to the query, which doesn't matter here.
  def targets(links)
    links.map { |link| URI(link['href']).then { |uri| [uri.path, uri.fragment] } }
  end

  it 'links each start page card to its help section, in a new tab' do
    get deposit_wizard_path

    links = learn_more_links
    expect(targets(links)).to eq(%w[deposit-new-portfolio deposit-add-to-existing deposit-standalone].map { |id| ['/help', id] })
    expect(links.map { |link| link['target'] }.uniq).to eq(['_blank'])
    expect(links.first.text.squish).to eq('Learn more about Create a new Portfolio (opens in a new tab)')
    expect(links.first['title']).to eq('Learn more')
  end

  it 'keeps the links outside the submit buttons' do
    get deposit_wizard_path

    expect(Nokogiri::HTML(response.body).css('button a')).to be_empty
  end

  it 'links each item_start mode to its help section' do
    get deposit_wizard_path
    patch deposit_wizard_advance_path(step: 'start'), params: { path: 'standalone' }
    follow_redirect! while response.redirect?

    expect(response.body).to include(I18n.t('enact.deposit_wizard.item_start.heading'))
    expect(targets(learn_more_links)).to eq([%w[/help deposit-type-known], %w[/help deposit-type-guided]])
  end
end
