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
      end

      def pending?
        @framebuffer_id.negative?
      end

      def setup
        @framebuffer_id = create_framebuffer

        GL.BindFramebuffer(GL::FRAMEBUFFER, @framebuffer_id)

        status = GL.CheckFramebufferStatus(GL::FRAMEBUFFER)
        pp [:framebuffer_status, status]
        puts
      end

      def bind(&block)
        setup unless @framebuffer_id.positive?

        GL.BindFramebuffer(GL::FRAMEBUFFER, @framebuffer_id)

        block&.call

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

      def unbind
        GL.BindFramebuffer(GL::FRAMEBUFFER, 0)
      end
    end
  end
end
