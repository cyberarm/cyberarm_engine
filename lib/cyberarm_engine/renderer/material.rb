module CyberarmEngine
  class Renderer
    class Material
      def initialize
        @base_color = CyberarmEngine::Vector.new(1.0, 1.0, 1.0)
        @base_color_texture = nil

        # R, G, B channels
        @occlusion_metallic_roughness_texture = nil

        @occlusion_strength = 1.0
        @metallic_factor = 0.5
        @roughness_factor = 0.5

        @normal_texture = nil
        @normal_scale = 1.0

        @emissive_texture = nil
        @emissive_factor = CyberarmEngine::Vector.new(1.0, 1.0, 1.0)
      end
    end
  end
end
