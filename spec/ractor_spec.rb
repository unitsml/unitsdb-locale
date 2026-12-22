# frozen_string_literal: true

require "spec_helper"

RSpec.describe "Ractor compatibility" do
  let(:corpus_dir) { File.expand_path("../conformance", __dir__) }

  before do
    skip "Ractor is required" unless defined?(Ractor) && Ractor.respond_to?(:new)
  end

  def ractor_value(ractor)
    ractor.respond_to?(:value) ? ractor.value : ractor.take
  end

  it "loads and formats in worker Ractors" do
    results = 4.times.map do |index|
      Ractor.new(corpus_dir, index) do |dir, position|
        corpus = UnitsdbLocale::Corpus.load(dir)
        formatter = UnitsdbLocale::Formatter.new(corpus)
        kilometer = UnitsdbLocale::Identity.new(unit: "u:meter", prefix: "p:kilo")
        second = UnitsdbLocale::Identity.new(unit: "u:second")
        expression = UnitsdbLocale::Expression.new(
          numerator: [kilometer],
          denominator: [second],
        )
        [
          formatter.format(kilometer, number: (position + 1).to_s,
                                      plural_category: "other", locale: "en"),
          formatter.format_expression(expression, number: "30.2", locale: "en"),
        ]
      end
    end

    expect(results.map { |ractor| ractor_value(ractor) }).to eq([
      ["1 kilometers", "30.2 kilometers per second"],
      ["2 kilometers", "30.2 kilometers per second"],
      ["3 kilometers", "30.2 kilometers per second"],
      ["4 kilometers", "30.2 kilometers per second"],
    ])
  end

  it "shares a frozen corpus between Ractors" do
    corpus = Ractor.make_shareable(UnitsdbLocale::Corpus.load(corpus_dir))

    results = 4.times.map do |position|
      Ractor.new(corpus, position) do |shared, index|
        formatter = UnitsdbLocale::Formatter.new(shared)
        kilometer = UnitsdbLocale::Identity.new(unit: "u:meter", prefix: "p:kilo")
        [
          formatter.display_name(kilometer, locale: "en"),
          formatter.quantity_name("q:length", locale: "en"),
          index,
        ]
      end
    end

    expect(results.map { |ractor| ractor_value(ractor) }).to eq([
      ["kilometers", "length", 0],
      ["kilometers", "length", 1],
      ["kilometers", "length", 2],
      ["kilometers", "length", 3],
    ])
  end
end
