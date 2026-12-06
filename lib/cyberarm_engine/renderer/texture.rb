module CyberarmEngine
  class Renderer
    # TODO: support loading DDS textures without first converting to RGBA
    #       see: https://gist.github.com/tilkinsc/13191c0c1e5d6b25fbe79bbd2288a673
    class Texture
      def self.from_gosu_image(name:, image:)
        new(name: name, width: image.width, height: image.height, blob: image.to_blob, pixel_format: GL::RGBA, pixel_type: GL_UNSIGNED_BYTE)
      end

      def initialize(name:, width:, height:, blob: nil, target: GL::TEXTURE_2D, pixel_format: GL::RGBA, pixel_type: GL::FLOAT)
        @name = name
        @width = width
        @height = height
        @blob = blob
        @target = target
        @pixel_format = pixel_format
        @pixel_type = pixel_type

        @texture_id = -1
        @bound = false

        CyberarmEngine::Renderer.texture_manager.add_texture(self)
      end

      def pending?
        @texture_id.negative?
      end

      def setup
      end

      def cleanup
      end

      def bound?
        @bound
      end

      def bind(&block)
        GL.BindTexture(@target, @texture_id)
        @bound = true

        block&.call

        unbind if block_given?
      end

      def unbind
        GL.BindTexture(@target, @texture_id)
        @bound = false
      end
    end
  end
end
