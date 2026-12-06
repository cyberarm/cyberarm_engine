module CyberarmEngine
  class Renderer
    class GBuffer
      def initialize(render_target:)
        @render_target = render_target

        @base_color_texture = Renderer::Texture.new(
          name: "_internal_g_buffer_#{rand(999_999_999)}",
          width: @render_target.width,
          height: @render_target.height,
          pixel_format: GL::RGBA
        )
        @normal_texture = Renderer::Texture.new(
          name: "_internal_g_buffer_#{rand(999_999_999)}",
          width: @render_target.width,
          height: @render_target.height,
          pixel_format: GL::RGB
        )
        @position_texture = Renderer::Texture.new(
          name: "_internal_g_buffer_#{rand(999_999_999)}",
          width: @render_target.width,
          height: @render_target.height,
          pixel_format: GL::RGB
        )
        @occulsion_metallness_roughness_ior_texture = Renderer::Texture.new(
          name: "_internal_g_buffer_#{rand(999_999_999)}",
          width: @render_target.width,
          height: @render_target.height,
          pixel_format: GL::RGBA
        )
      end

      def pending?
        [
          @render_target,
          @base_color_texture,
          @normal_texture,
          @position_texture,
          @occulsion_metallness_roughness_ior_texture
        ].any?(&:pending?)
      end

      def setup
        @render_target.setup if @render_target.pending?

        textures = [
          @base_color_texture,
          @normal_texture,
          @position_texture,
          @occulsion_metallness_roughness_ior_texture
        ].each do |texture|
          next unless texture.pending?

          texture.setup
        end
      end

      # Notify texture manager that we've no longer using some textures
      def cleanup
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
    end
  end
end
