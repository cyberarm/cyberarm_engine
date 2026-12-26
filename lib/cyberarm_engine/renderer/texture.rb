module CyberarmEngine
  class Renderer
    # TODO: support loading DDS textures without first converting to RGBA
    #       see: https://gist.github.com/tilkinsc/13191c0c1e5d6b25fbe79bbd2288a673
    class Texture
      include OpenGLHelper

      def self.from_gosu_image(name:, image:)
        new(name: name, width: image.width, height: image.height, blob: image.to_blob, internal_pixel_format: GL::SRGB_ALPHA, pixel_format: GL::RGBA, pixel_type: GL::UNSIGNED_BYTE)
      end

      attr_reader :name, :width, :height, :blob, :target, :internal_pixel_format, :pixel_format, :pixel_type

      def initialize(name:, width:, height:, blob: nil, target: GL::TEXTURE_2D, internal_pixel_format: nil, pixel_format: GL::RGBA, pixel_type: GL::UNSIGNED_BYTE)
        @name = name
        @width = width
        @height = height
        @blob = blob
        @target = target
        @internal_pixel_format = internal_pixel_format || pixel_format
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
        raise "No. Texture already setup!" if @texture_id.positive?

        @texture_id = create_texture
        gl_error!

        bind do
          # FIXME: These parameters should be configurable
          parameter(GL::TEXTURE_MIN_FILTER, GL::NEAREST)
          gl_error!
          parameter(GL::TEXTURE_MAG_FILTER, GL::NEAREST)
          gl_error!
          parameter(GL::TEXTURE_WRAP_S, GL::CLAMP_TO_EDGE)
          gl_error!
          parameter(GL::TEXTURE_WRAP_T, GL::CLAMP_TO_EDGE)
          gl_error!

          GL.TexImage2D(
            @target,
            0, # (mipmap / level of detail) level
            @internal_pixel_format,
            @width,
            @height,
            0, # border: must be zero according to the docs.
            @pixel_format,
            @pixel_type,
            @blob ? @blob : nil
          )
          gl_error!
        end
      end

      def cleanup
        CyberarmEngine::Renderer.texture_manager.remove_texture(self)
      end

      def bound?
        @bound
      end

      def id
        @texture_id
      end

      def bind(&block)
        GL.BindTexture(@target, @texture_id)
        @bound = true

        block&.call(self)

        unbind if block_given?
      end

      def parameter(name, param)
        raise "Texture is not bound!" unless bound?

        case param
        when Integer
          GL.TexParameteri(@target, name, param)
        when Float
          GL.TexParameterf(@target, name, param)
        else
          raise "Unknown parameter type: #{param.class}, expected Float or Integer"
        end
        gl_error!
      end

      def unbind
        GL.BindTexture(@target, 0)
        @bound = false
      end
    end
  end
end
