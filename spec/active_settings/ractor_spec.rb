# frozen_string_literal: true

require 'spec_helper'

# A non-main Ractor may only read shareable objects.
# JRuby and TruffleRuby have no Ractor at all; Ractor#value, which the examples
# running code inside a Ractor rely on, came with Ruby 4.0.
ractor_value = defined?(Ractor) && Ractor.method_defined?(:value)

RSpec.describe 'Ractor compatibility', if: defined?(Ractor) do # rubocop:disable RSpec/DescribeClass
  let(:settings_class) do
    Class.new(ActiveSettings::Base) do
      source File.expand_path('../fixtures/settings.yml', __dir__)
    end
  end

  let(:settings) { settings_class.instance }

  around do |example|
    experimental = Warning[:experimental]
    Warning[:experimental] = false
    example.run
  ensure
    Warning[:experimental] = experimental
  end

  it 'exposes a shareable version string' do
    expect(Ractor.shareable?(ActiveSettings::VERSION::STRING)).to be(true)
  end

  describe '#freeze' do
    it 'does not make the settings shareable: leaf values stay mutable' do
      expect(Ractor.shareable?(settings.freeze)).to be(false)
    end
  end

  describe '#make_shareable!' do
    it 'returns the settings themselves' do
      expect(settings.make_shareable!).to be(settings)
    end

    it 'makes the settings shareable' do
      expect(Ractor.shareable?(settings.make_shareable!)).to be(true)
    end

    it 'freezes leaf values' do
      expect(settings.make_shareable!.string).to be_frozen
    end

    it 'refuses settings holding a lazy Proc' do
      settings[:lazy] = -> { 1 }

      expect { settings.make_shareable! }.to raise_error(Ractor::Error)
    end

    it 'lets a non-main Ractor read nested settings', if: ractor_value do
      threshold = Ractor.new(settings.make_shareable!) { |shared| shared.deep.nested.warn_threshold }.value

      expect(threshold).to eq(100)
    end

    it 'lets a non-main Ractor reach the singleton instance', if: ractor_value do
      settings.make_shareable!
      value = Ractor.new(settings_class) { |klass| klass.instance.nested.foo }.value

      expect(value).to eq('bar')
    end
  end
end
