module CyberarmEngine
  class Renderer
    class Material
      INDEX_OF_REFRACTION_AIR = 1.000273
      INDEX_OF_REFRACTION_WATER = 1.333
      INDEX_OF_REFRACTION_ICE = 1.31
      INDEX_OF_REFRACTION_GLASS = 1.52
      INDEX_OF_REFRACTION_DIAMOND = 2.417

      def initialize
        @base_color = CyberarmEngine::Vector.new(1.0, 1.0, 1.0, 1.0)
        @base_color_texture = nil

        # R, G, B, A channels
        @occlusion_metallic_roughness_ior_texture = nil

        @occlusion_strength = 1.0
        @metallic_factor = 0.5
        @roughness_factor = 0.5
        @index_of_refraction_factor = INDEX_OF_REFRACTION_AIR

        @normal_texture = nil
        @normal_scale = 1.0

        @emissive_texture = nil
        @emissive_factor = CyberarmEngine::Vector.new(1.0, 1.0, 1.0)
      end
    end
  end
end
