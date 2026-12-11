# frozen_string_literal: true

# Borrowed from [config gem](https://github.com/rubyconfig/config)
# See: https://github.com/rubyconfig/config/blob/master/lib/config/options.rb

module ActiveSettings
  class Config < OpenStruct # rubocop:disable Style/OpenStructUse

    delegate :each, :each_key, :each_value, :collect, :keys, :empty?, to: :marshal_dump


    # Tests key *existence*, not the truthiness of its value:
    # a key whose value is `false` or `nil` still exists.
    def key?(key)
      marshal_dump.key?(key.to_sym)
    end


    def fetch(key, default = nil)
      return self[key] if key?(key)

      if block_given?
        yield
      else
        default
      end
    end


    def to_hash
      ActiveSettings.to_hash(self)
    end

    alias to_h to_hash


    def to_json(*)
      to_hash.to_json(*)
    end


    def merge!(other)
      # Use the raw hash (Procs left untouched) so merging does not eagerly
      # evaluate lazy values stored as Procs.
      current = ActiveSettings.to_raw_hash(self)
      other = other.dup
      ActiveSettings.deep_merge_hash!(current, other)
      marshal_load(ActiveSettings.from_hash(current).marshal_dump)
      self
    end


    def freeze
      ActiveSettings.deep_freeze(self)
      super
    end


    # Freezes the settings all the way down, leaf values included, so that any
    # Ractor can read them. #freeze stops at the containers: Strings and raw
    # Hashes stay mutable, which keeps the settings unshareable.
    #
    # Raises Ractor::Error when a value cannot be shared, a lazy Proc for one.
    # Only available on engines that provide Ractor (not JRuby nor TruffleRuby).
    def make_shareable!
      Ractor.make_shareable(self)
    end


    # rubocop:disable-next Style/SoleNestedConditional
    def method_missing(method_name, *args)
      return super if method_name == :respond_to_missing?

      if ActiveSettings.fail_on_missing && method_name !~ /.*(?==\z)/m
        raise KeyError, "key not found: #{method_name.inspect}" unless key?(method_name)
      end

      super
    end


    def respond_to_missing?(method_name, include_private = false)
      key?(method_name) || super
    end

    public :respond_to_missing?

  end
end
