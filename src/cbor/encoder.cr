module CBOR
  module Encoder
    extend self

    def encode(value : Value, io : IO)
      case value
      when Nil  then write_initial_byte(io, 7_u8, 22_u8)
      when Bool then write_initial_byte(io, 7_u8, value ? 21_u8 : 20_u8)
      when Int  then value >= 0 ? write_uint(io, 0_u8, value.to_u64) : write_uint(io, 1_u8, (-1 - value).to_u64)
      when Float32
        write_initial_byte(io, 7_u8, 26_u8)
        io.write_bytes(value, IO::ByteFormat::BigEndian)
      when Float64
        write_initial_byte(io, 7_u8, 27_u8)
        io.write_bytes(value, IO::ByteFormat::BigEndian)
      when String
        bytes = value.to_slice
        write_uint(io, 3_u8, bytes.size.to_u64)
        io.write(bytes)
      when Bytes
        write_uint(io, 2_u8, value.size.to_u64)
        io.write(value)
      when Array
        write_uint(io, 4_u8, value.size.to_u64)
        value.each { |v| encode(v, io) }
      when Hash
        write_uint(io, 5_u8, value.size.to_u64)
        value.each { |k, v| encode(k, io); encode(v, io) }
      when Tag
        write_uint(io, 6_u8, value.id)
        encode(value.content, io)
      end
    end

    def write_uint(io : IO, major : UInt8, val : UInt64)
      if val < 24
        write_initial_byte(io, major, val.to_u8)
      elsif val <= UInt8::MAX
        write_initial_byte(io, major, 24_u8); io.write_byte(val.to_u8)
      elsif val <= UInt16::MAX
        write_initial_byte(io, major, 25_u8); io.write_bytes(val.to_u16, IO::ByteFormat::BigEndian)
      elsif val <= UInt32::MAX
        write_initial_byte(io, major, 26_u8); io.write_bytes(val.to_u32, IO::ByteFormat::BigEndian)
      else
        write_initial_byte(io, major, 27_u8); io.write_bytes(val, IO::ByteFormat::BigEndian)
      end
    end

    def write_initial_byte(io : IO, major : UInt8, info : UInt8)
      io.write_byte(((major << 5) | (info & 0x1F)).to_u8)
    end
  end
end
