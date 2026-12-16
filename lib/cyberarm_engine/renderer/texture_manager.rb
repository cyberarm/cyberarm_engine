module CyberarmEngine
  class Renderer
    class TextureManager
      def initialize
        @textures = []
      end

      def memory_usage
        0
      end

      def setup
      end

      def cleanup
      end

      def add_texture(texture)
        @textures << texture
      end

      def remove_texture(texture)
        @textures.delete(texture)
        texture.delete_texture(@texture_id)
      end
    end
  end
end
