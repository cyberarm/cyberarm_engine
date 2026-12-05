module CyberarmEngine
  class Renderer
    class RenderObject
      def initialize(model:, light:, transform:, bone: nil)
        @light = light
        @model = model
        @transform = transform
        @bone = bone
      end

      def transform
        @bone ? @bone.transform : @transform
      end

      # Attach to bone, use bone's transform instead of own transform
      def attach(bone)
        @bone = bone
      end

      def detach
        @bone = nil
      end
    end
  end
end
