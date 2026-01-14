module CBOR
  module Debug
    extend self

    def to_diagnostic(value : Value) : String
      case value
      when Nil    then "null"
      when Bool   then value.to_s
      when Int    then value.to_s
      when Float  then value.to_s
      when String then value.inspect
      when Bytes
        "h'#{value.hexstring}'"
      when Array
        "[#{value.map { |v| to_diagnostic(v) }.join(", ")}]"
      when Hash
        pairs = value.map { |k, v| "#{to_diagnostic(k)}: #{to_diagnostic(v)}" }
        "{#{pairs.join(", ")}}"
      when Tag
        "#{value.id}(#{to_diagnostic(value.content)})"
      else
        "unknown"
      end
    end

    def inspect_hex(data : Bytes)
      puts "Offset | Hex Bytes  | Structure"
      puts "-------|------------|----------------"
      io = IO::Memory.new(data)
      inspect_node(io, 0)
    end

    private def inspect_node(io : IO, indent : Int32)
      return if io.pos >= io.size

      start_pos = io.pos
      byte = io.read_byte.not_nil!
      major = (byte >> 5) & 0x07
      info = byte & 0x1F
      prefix = "  " * indent

      case major
      when 0, 1 # Integers
        val, raw = read_with_raw(io, info, byte)
        label = major == 0 ? "Positive Int" : "Negative Int"
        render_line(start_pos, raw, "#{prefix}#{label}: #{val}")
      when 2, 3 # Bytes & Strings
        len, raw_len = read_with_raw(io, info, byte)
        content = Bytes.new(len.to_i)
        io.read_fully(content)
        label = major == 2 ? "Bytes" : "String"
        val_display = major == 3 ? String.new(content).inspect : content.hexstring
        render_line(start_pos, raw_len + content, "#{prefix}#{label}(#{len}): #{val_display}")
      when 4 # Array
        len, raw = read_with_raw(io, info, byte)
        render_line(start_pos, raw, "#{prefix}Array(size: #{len})")
        len.times { inspect_node(io, indent + 1) }
      when 5 # Map
        len, raw = read_with_raw(io, info, byte)
        render_line(start_pos, raw, "#{prefix}Map(size: #{len})")
        len.times do
          inspect_node(io, indent + 1) # Key
          inspect_node(io, indent + 1) # Value
        end
      when 6 # Tag
        id, raw = read_with_raw(io, info, byte)
        render_line(start_pos, raw, "#{prefix}Tag(##{id})")
        inspect_node(io, indent + 1)
      when 7 # Simple/Float
        handle_simple_inspect(io, info, byte, start_pos, prefix)
      end
    end

    private def read_with_raw(io, info, head)
      buf = IO::Memory.new
      buf.write_byte(head)
      val = case info
            when 0..23 then info.to_u64
            when 24    then b = io.read_byte.not_nil!; buf.write_byte(b); b.to_u64
            when 25    then v = io.read_bytes(UInt16, IO::ByteFormat::BigEndian); buf.write_bytes(v, IO::ByteFormat::BigEndian); v.to_u64
            when 26    then v = io.read_bytes(UInt32, IO::ByteFormat::BigEndian); buf.write_bytes(v, IO::ByteFormat::BigEndian); v.to_u64
            when 27    then v = io.read_bytes(UInt64, IO::ByteFormat::BigEndian); buf.write_bytes(v, IO::ByteFormat::BigEndian); v
            else            0_u64
            end
      {val, buf.to_slice}
    end

    private def handle_simple_inspect(io, info, head, pos, prefix)
      case info
      when 20, 21, 22
        val = info == 22 ? "null" : (info == 21).to_s
        render_line(pos, Bytes[head], "#{prefix}Simple: #{val}")
      when 26, 27
        type = info == 26 ? Float32 : Float64
        val = io.read_bytes(type, IO::ByteFormat::BigEndian)
        buf = IO::Memory.new; buf.write_byte(head); buf.write_bytes(val, IO::ByteFormat::BigEndian)
        render_line(pos, buf.to_slice, "#{prefix}#{type}: #{val}")
      end
    end

    private def render_line(pos, raw, text)
      hex = raw.map { |b| b.to_s(16, precision: 2).upcase }.join(" ")
      hex_short = hex.size > 10 ? "#{hex[0..10]}_" : hex.ljust(12)
      printf("%04X   | %s | %s\n", pos, hex_short, text)
    end
  end
end
