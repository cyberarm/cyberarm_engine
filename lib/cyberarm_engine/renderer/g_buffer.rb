module CyberarmEngine
  class Renderer
    class GBuffer
      def initialize(render_target:)
        @render_target = render_target

        @base_color_texture = Renderer::Texture.new(
          name: "_internal_g_buffer_#{object_id}_base_color",
          width: @render_target.width,
          height: @render_target.height,
          pixel_format: GL::RGBA
        )
        @normal_texture = Renderer::Texture.new(
          name: "_internal_g_buffer_#{object_id}_normal",
          width: @render_target.width,
          height: @render_target.height,
          pixel_format: GL::RGB
        )
        @position_texture = Renderer::Texture.new(
          name: "_internal_g_buffer_#{object_id}_position",
          width: @render_target.width,
          height: @render_target.height,
          pixel_format: GL::RGB
        )
        @occulsion_metallness_roughness_ior_texture = Renderer::Texture.new(
          name: "_internal_g_buffer_#{object_id}_omri",
          width: @render_target.width,
          height: @render_target.height,
          pixel_format: GL::RGBA
        )
      end

      def width
        @render_target.width
      end

      def height
        @render_target.height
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

        @render_target.bind do
          textures.each do |texture|
            GL.FramebufferTexture2D(
              GL::FRAMEBUFFER,
              GL::COLOR_ATTACHMENT0 + @render_target.next_color_attachment_index,
              texture.target,
              texture.id,
              0
            )
          end
        end
      end

      # Notify texture manager that we're no longer using some textures
      def cleanup
        [
          @base_color_texture,
          @normal_texture,
          @position_texture,
          @occulsion_metallness_roughness_ior_texture
        ].each(&:cleanup)
      end

      def bind(mode = GL::FRAMEBUFFER, &block)
        @render_target.bind(mode) do
          block&.call(self)

          unbind if block_given?
        end
      end

      def unbind
        @render_target.unbind
      end
    end
  end
end
