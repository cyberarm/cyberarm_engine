module CyberarmEngine
  class Renderer
    # Framebuffer abstraction
    class RenderTarget
      include OpenGLHelper

      attr_reader :width, :height
      def initialize(width:, height:, color_buffer: true, depth_buffer: true)
        @width = width
        @height = height

        @color_buffer = color_buffer
        @depth_buffer = depth_buffer

        @color_buffer_writable = true
        @depth_buffer_writable = true

        @framebuffer_id = -1
        @color_buffer_texture = nil
        @depth_buffer_texture = nil

        if @color_buffer
          @color_buffer_texture = Texture.new(
            name: "_internal_render_target_#{object_id}_color",
            width: @width,
            height: @height,
            pixel_format: GL::RGBA, # TODO: Use RGBF16/32 when we get around to HDR
          )
        end

        if @depth_buffer
          @depth_buffer_texture = Texture.new(
            name: "_internal_render_target_#{object_id}_color",
            width: @width,
            height: @height,
            pixel_format: GL::DEPTH_COMPONENT
          )
        end

        @color_attachment_index = -1
      end

      def pending?
        @framebuffer_id.negative?
      end

      def setup
        raise "No. RenderTarget already setup!" if @framebuffer_id.positive?

        @framebuffer_id = create_framebuffer

        @color_buffer_texture.setup if @color_buffer_texture&.pending?
        @depth_buffer_texture.setup if @depth_buffer_texture&.pending?

        bind do
          if @color_buffer
            GL.FramebufferTexture2D(
              GL::FRAMEBUFFER,
              GL::COLOR_ATTACHMENT0 + next_color_attachment_index,
              @color_buffer_texture.target,
              @color_buffer_texture.id,
              0
            )
          end

          GL.FramebufferTexture2D(
            GL::FRAMEBUFFER,
            GL::DEPTH_ATTACHMENT,
            @depth_buffer_texture.target,
            @depth_buffer_texture.id,
            0
          )

          status = GL.CheckFramebufferStatus(GL::FRAMEBUFFER)
          pp [:framebuffer_status, status, GL::FRAMEBUFFER_COMPLETE]
        end
      end

      def bind(mode = GL::FRAMEBUFFER, &block)
        GL.BindFramebuffer(mode, @framebuffer_id)

        block&.call(self)

        unbind if block_given?
      end

      def color_buffer_writable=(boolean)
        @color_buffer_writable = boolean
      end

      def depth_buffer_writable=(boolean)
        @depth_buffer_writable = boolean
      end

      def color_buffer_writable?
        @color_buffer_writable
      end

      def depth_buffer_writable?
        @depth_buffer_writable
      end

      def next_color_attachment_index
        @color_attachment_index += 1

        max_attachments = CyberarmEngine::Renderer::OPENGL_CONFIGURATION[GL::MAX_COLOR_ATTACHMENTS]
        if max_attachments < @color_attachment_index + 1
          raise "Maximum number of color attachments exceeded! (max: #{max_attachments}, value: #{@color_attachment_index + 1})"
        end

        @color_attachment_index
      end

      def unbind
        GL.BindFramebuffer(GL::FRAMEBUFFER, 0)
      end
    end
  end
end
