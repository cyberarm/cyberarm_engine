module CyberarmEngine
  class Renderer
    class RenderObject
      attr_reader :model, :light, :transform, :bone
      def initialize(model: nil, light: nil, transform: CyberarmEngine::Transform.identity, bone: nil)
        raise "Model or Light must be provided" if model.nil? && light.nil?

        @light = light
        @model = model
        @transform = transform
        @bone = bone
      end

      def transform
        @bone ? @bone.transform : @transform
      end

      def model?
        @model
      end

      def light?
        @light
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
