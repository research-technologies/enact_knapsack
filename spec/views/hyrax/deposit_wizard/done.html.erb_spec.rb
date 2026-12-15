# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'hyrax/deposit_wizard/done.html.erb', type: :view do
  let(:deposit_wizard) do
    double('deposit_wizard', last_deposited: deposited, continue_in_portfolio_id: nil, portfolio_hierarchy: nil)
  end

  before do
    # Hyku has its own copy of this view, which the shared knapsack view path context doesn't
    # get ahead of here.
    view.lookup_context.prepend_view_paths([HykuKnapsack::Engine.root.join('app', 'views').to_s])
    # A helper method of the wizard's controller, so not on a plain view.
    without_partial_double_verification { allow(view).to receive(:deposit_wizard).and_return(deposit_wizard) }
    render template: 'hyrax/deposit_wizard/done'
  end

  context 'after a deposit' do
    let(:deposited) { { 'id' => 'a1', 'work_type' => 'PortfolioArtefact', 'title' => 'Tide', 'path' => '/concern/portfolio_artefacts/a1' } }

    it 'names the type deposited' do
      expect(view.content_for(:page_header)).to include('Artefact deposited')
      expect(rendered).to have_link('View artefact', href: '/concern/portfolio_artefacts/a1')
    end
  end

  context 'with no deposit to show' do
    let(:deposited) { nil }

    it 'falls back to plain wording' do
      expect(view.content_for(:page_header)).to include('Deposit complete')
      expect(rendered).to include('Your deposit is complete.')
      expect(rendered).to have_link('Make another deposit')
    end
  end
end
