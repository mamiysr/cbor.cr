require "./cbor/*"

module CBOR
  VERSION = "0.1.0"

  def self.encode(value : Value, io : IO)
    Encoder.encode(value, io)
  end

  def self.encode(value : Value) : Bytes
    io = IO::Memory.new
    Encoder.encode(value, io)
    io.to_slice
  end

  def self.decode(io : IO) : Value
    Decoder.decode(io)
  end

  def self.decode(data : Bytes) : Value
    io = IO::Memory.new(data)
    Decoder.decode(io)
  end

  def self.inspect_hex(data : Bytes)
    Debug.inspect_hex(data)
  end

  def self.diagnose(data : Bytes) : String
    value = decode(data)
    Debug.to_diagnostic(value)
  end

  def self.diagnose(io : IO) : String
    value = decode(io)
    Debug.to_diagnostic(value)
  end
end
