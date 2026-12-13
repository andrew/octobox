# frozen_string_literal: true

class SearchParser
  VALUE = /["'][^"']+["']|[^"'\s,]+/

  attr_accessor :freetext
  attr_accessor :operators

  def initialize(query)
    query = query.to_s
    @operators = {}

    ss = StringScanner.new(query)
    freetext = []

    loop do
      # scan for key
      start = ss.pos
      ss.scan_until(/([^'"]?\-?\w+):\s?/)
      if ss.captures
        freetext << query.byteslice(start, ss.pos - ss.matched_size - start)
        key = ss.captures[0].strip.to_sym
        @operators[key] ||= []

        # scan for value
        values = ss.scan(/,*(?:#{VALUE}(?:,+#{VALUE})*,*)?/)
        @operators[key].concat(values.scan(VALUE))
      else
        break
      end
    end

    freetext << ss.rest
    @freetext = freetext.map(&:strip).reject(&:empty?).join(' ')
  end

  def [](key)
    values = @operators[key.to_sym] || []
    values.map do |value|
      if ["'", '"'].include?(value[0])
        value[1, value.length - 2]
      else
        value
      end
    end
  end

  def []=(key, value)
    @operators[key.to_sym] = value
  end
end
