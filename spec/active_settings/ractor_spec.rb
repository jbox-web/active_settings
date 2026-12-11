# frozen_string_literal: true

require 'spec_helper'

# A non-main Ractor may only read shareable constants.
RSpec.describe 'Ractor compatibility' do # rubocop:disable RSpec/DescribeClass
  it 'exposes a shareable version string' do
    expect(Ractor.shareable?(ActiveSettings::VERSION::STRING)).to be(true)
  end
end
