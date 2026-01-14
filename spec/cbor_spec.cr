require "spec"
require "../src/cbor"

describe "CBOR Core" do
  it "encodes and decodes integers" do
    CBOR.decode(CBOR.encode(10)).should eq(10)
    CBOR.decode(CBOR.encode(-5)).should eq(-5)
    CBOR.decode(CBOR.encode(1000)).should eq(1000)
  end

  it "encodes and decodes strings" do
    bytes = CBOR.encode("Hello Crystal")
    CBOR.decode(bytes).should eq("Hello Crystal")
  end

  it "handles tags" do
    tag = CBOR::Tag.new(1_u64, "2026-01-14")
    bytes = CBOR.encode(tag)
    decoded = CBOR.decode(bytes).as(CBOR::Tag)
    decoded.id.should eq(1_u64)
    decoded.content.should eq("2026-01-14")
  end

  it "encodes and decodes arrays" do
    data = [1, 2, "test", true]
    decoded = CBOR.decode(CBOR.encode(data)).as(Array(CBOR::Value))
    decoded.should eq(data)
  end

  it "encodes and decodes maps" do
    data = {"key" => "value", 10 => 20}
    encoded = CBOR.encode(data)
    decoded = CBOR.decode(encoded).as(Hash(CBOR::Value, CBOR::Value))
    decoded["key"].should eq("value")
    decoded[10].should eq(20)
  end

  it "handles nested structures" do
    structure = {
      "name"     => "Crystal",
      "author"   => "mamiysr",
      "versions" => [1.0, 1.18],
      "active"   => true,
      "meta"     => CBOR::Tag.new(55799, 123), # Self-describe CBOR tag
    }

    encoded = CBOR.encode(structure)
    decoded = CBOR.decode(encoded)

    decoded.should be_a(Hash(CBOR::Value, CBOR::Value))
  end

  it "encodes and decodes Custom Tags" do
    my_uri = "https://crystal-lang.org"
    tag = CBOR::Tag.new(32_u64, my_uri)

    encoded = CBOR.encode(tag)
    decoded = CBOR.decode(encoded).as(CBOR::Tag)

    decoded.id.should eq(32)
    decoded.content.should eq(my_uri)
  end
end
