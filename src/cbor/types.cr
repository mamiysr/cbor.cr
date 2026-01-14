module CBOR
  alias Value = Nil | Bool | Int8 | Int16 | Int32 | Int64 | UInt8 | UInt16 | UInt32 | UInt64 |
                Float32 | Float64 | String | Bytes | Array(Value) | Hash(Value, Value) | Tag

  class Tag
    property id : UInt64
    property content : Value

    def initialize(@id : UInt64, @content : Value)
    end

    def ==(other : Tag)
      id == other.id && content == other.content
    end
  end
end
