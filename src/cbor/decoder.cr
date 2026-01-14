module CBOR
  module Decoder
    extend self

    def decode(io : IO) : Value
      byte = io.read_byte || raise IO::EOFError.new
      major = ((byte >> 5) & 0x07).to_u8
      info = (byte & 0x1F).to_u8

      case major
      when 0 then read_uint(io, info)
      when 1 then -1_i64 - read_uint(io, info).to_i64
      when 2
        len = read_uint(io, info); b = Bytes.new(len.to_i); io.read_fully(b); b
      when 3
        len = read_uint(io, info); b = Bytes.new(len.to_i); io.read_fully(b); String.new(b)
      when 4
        len = read_uint(io, info); Array(Value).new(len.to_i) { decode(io) }
      when 5
        len = read_uint(io, info); h = Hash(Value, Value).new
        len.times { h[decode(io)] = decode(io) }; h
      when 6
        id = read_uint(io, info); content = decode(io); Tag.new(id, content)
      when 7 then decode_simple(io, info)
      else        raise "Invalid Major Type"
      end
    end

    private def read_uint(io, info) : UInt64
      case info
      when 0..23 then info.to_u64
      when 24    then io.read_byte.not_nil!.to_u64
      when 25    then io.read_bytes(UInt16, IO::ByteFormat::BigEndian).to_u64
      when 26    then io.read_bytes(UInt32, IO::ByteFormat::BigEndian).to_u64
      when 27    then io.read_bytes(UInt64, IO::ByteFormat::BigEndian)
      else            raise "Invalid UInt info"
      end
    end

    private def decode_simple(io, info) : Value
      case info
      when 20 then false
      when 21 then true
      when 22 then nil
      when 26 then io.read_bytes(Float32, IO::ByteFormat::BigEndian)
      when 27 then io.read_bytes(Float64, IO::ByteFormat::BigEndian)
      else         raise "Unsupported simple value"
      end
    end
  end
end
