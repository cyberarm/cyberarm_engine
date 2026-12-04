require "opengl"

require_relative "renderer/camera"
require_relative "renderer/texture"
require_relative "renderer/material"
require_relative "renderer/shader"
require_relative "renderer/model"
require_relative "renderer/mesh"
require_relative "renderer/g_buffer"

require_relative "renderer/texture_manager"
require_relative "renderer/material_manager"
require_relative "renderer/shader_manager"
require_relative "renderer/model_manager"

require_relative "renderer/scene"

module CyberarmEngine
  # OpenGL 3.3 deferred renderer with forward rendered transparent objects
  # "Owns" all persistent state, i.e. textures, shaders, mesh data, and materials.
  class Renderer
    attr_reader :texture_manager, :material_manager, :model_manager, :shader_manager

    def initialize
      @texture_manager = TextureManager.new
      @material_manager = MaterialManager.new
      @shader_manager = ShaderManager.new
      @model_manager = ModelManager.new

      @render_target = nil
    end

    def render_target=(target)
      raise "`target` is not a RenderTarget" unless target.is_a?(CyberarmEngine::Renderer::RenderTarget)

      @render_target = target
    end

    # ensure that all required data has been loaded (mesh data, textures, etc.)
    def prepare(scene)

    end

    def render(scene)
      # clear
      # depth pre-pass
      # deferred renderer
      #   g buffer
      #     use depth pre-pass to eager `discard` texels that are behind other opaque geometry
      #   lighting
      # forward renderer (if there are any visible transparent meshes)
      #   use depth pre-pass to eager `discard` texels that are hidden behind opaque geometry
      #   merge deferred and forward render result
      # post processing
      # present
    end
  end
end
