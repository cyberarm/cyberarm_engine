module CyberarmEngine
  class Renderer
    class GBuffer
      def initialize(render_target:)
        @render_target = render_target

        setup
      end

      def setup
        @base_color_texture = Renderer::Texture.new
        @normal_texture = Renderer::Texture.new
        @position_texture = Renderer::Texture.new
        @occulsion_metallness_roughness_ior_texture = Renderer::Texture.new
      end

      def bind(&block)
        @render_target.bind do
          glClearColor(0.0, 0.0, 0.0, 1.0)
          glClear(GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT)

          glFramebufferTexture2D(GL_FRAMEBUFFER, )
          block&.call

          unbind if block_given?
        end
      end

      def unbind
      end

      # Notify texture manager that we've no longer using some textures
      def cleanup
      end
    end
  end
end
