require "opengl"

GL.load_lib

require_relative "renderer/opengl_helper"

require_relative "renderer/camera"
require_relative "renderer/texture"
require_relative "renderer/material"
require_relative "renderer/shader"
require_relative "renderer/model"
require_relative "renderer/mesh"
require_relative "renderer/light"
require_relative "renderer/bone"
require_relative "renderer/skeleton"
require_relative "renderer/render_target"
require_relative "renderer/g_buffer"

require_relative "renderer/texture_manager"
require_relative "renderer/material_manager"
require_relative "renderer/shader_manager"
require_relative "renderer/model_manager"
require_relative "renderer/light_manager"

require_relative "renderer/scene"
require_relative "renderer/render_object"
require_relative "renderer/sound_object"

module CyberarmEngine
  # OpenGL 3.3 deferred renderer with forward rendered transparent objects
  # "Owns" all persistent state, i.e. textures, shaders, mesh data, and materials.
  class Renderer
    OPENGL_CONFIGURATION = {}

    # global opengl buffer/memory managers
    @texture_manager = TextureManager.new
    @material_manager = MaterialManager.new
    @shader_manager = ShaderManager.new
    @model_manager = ModelManager.new
    @light_manager = LightManager.new

    def self.texture_manager
      @texture_manager
    end

    def self.material_manager
      @material_manager
    end

    def self.shader_manager
      @shader_manager
    end

    def self.model_manager
      @model_manager
    end

    def self.light_manager
      @light_manager
    end

    # Get estimated gpu memory usage from all managers, in bytes
    def self.memory_usage
      [
        @texture_manager.memory_usage,
        @material_manager.memory_usage,
        @shader_manager.memory_usage,
        @light_manager.memory_usage
      ].sum
    end

    attr_reader :width, :height

    def initialize(width:, height:)
      @width = width
      @height = height

      @deferred_render_target = RenderTarget.new(width: width, height: height, color_buffer: false, depth_buffer: true)
      @forward_render_target = RenderTarget.new(width: width, height: height, color_buffer: true, depth_buffer: true)
      @render_target = @deferred_render_target
      @g_buffer = GBuffer.new(render_target: @render_target)
    end

    def read_opengl_configuration
      # reading these values requires a current opengl context, i.e. `Gosu.gl { read_opengl_configuration }`

      int = "    "
      [
        GL::MAX_COLOR_ATTACHMENTS,
        GL::MAX_COMBINED_TEXTURE_IMAGE_UNITS,
        GL::MAX_CLIP_DISTANCES,
        GL::MAX_COMBINED_FRAGMENT_UNIFORM_COMPONENTS,
        GL::MAX_FRAGMENT_UNIFORM_COMPONENTS,
        GL::MAX_FRAGMENT_UNIFORM_BLOCKS,
        GL::MAX_COMBINED_VERTEX_UNIFORM_COMPONENTS,
        GL::MAX_VERTEX_UNIFORM_COMPONENTS,
        GL::MAX_VERTEX_UNIFORM_BLOCKS,
        GL::MAX_VARYING_COMPONENTS,
        GL::MAX_COMBINED_UNIFORM_BLOCKS,
        GL::MAX_UNIFORM_BLOCK_SIZE,
        GL::MAX_VARYING_FLOATS,
        GL::MAX_VERTEX_ATTRIBS,
        GL::MAX_VERTEX_TEXTURE_IMAGE_UNITS,
        GL::MAX_VERTEX_OUTPUT_COMPONENTS,
        GL::MAX_CUBE_MAP_TEXTURE_SIZE,
        GL::MAX_CUBE_MAP_TEXTURE_SIZE,
        GL::MAX_RECTANGLE_TEXTURE_SIZE,
        GL::MAX_TEXTURE_SIZE,
        GL::MAX_TEXTURE_IMAGE_UNITS,
        GL::MAX_RENDERBUFFER_SIZE,
        GL::MAX_VIEWPORT_DIMS,
        GL::NUM_COMPRESSED_TEXTURE_FORMATS,
        GL::EXTENSIONS,
        GL::MAJOR_VERSION,
        GL::MINOR_VERSION
      ].each do |var|
        GL.GetIntegerv(var, int)
        OPENGL_CONFIGURATION[var] = int.unpack1("L")
      end

      OPENGL_CONFIGURATION.freeze
    end

    # ensure that all required data has been loaded (mesh data, textures, lights, etc.)
    def prepare(scene)
      read_opengl_configuration unless OPENGL_CONFIGURATION.frozen?

      @deferred_render_target.setup if @deferred_render_target.pending?
      @forward_render_target.setup if @forward_render_target.pending?
      @g_buffer.setup if @g_buffer.pending?

      Renderer.model_manager.models.select(&:pending?).each do |model|
        Renderer.model_manager.setup_model(model)
      end

      Renderer.shader_manager.shaders.select(&:pending?).each do |shader|
        Renderer.shader_manager.setup_shader(shader)
      end
    end

    # this is the fun result, tearful development bit.
    #
    # clear
    # depth pre-pass
    # deferred renderer
    #   g buffer
    #     use depth pre-pass to eager `discard` texels that are behind other opaque geometry
    # forward renderer (if there are any visible transparent meshes)
    #   use depth pre-pass to eager `discard` texels that are hidden behind opaque geometry
    #   write "stencil" to make excluding forward rendered objects from deferred rendered objects easy
    #   merge deferred and forward render result
    # post processing
    #   shadows*
    #   lighting*
    #   screen space reflections
    #   screen space ambient occulsion
    #   depth of field
    #   bloom
    #   chromatic aberration
    #   color balance
    #   tone mapping
    #   vignette
    #   sharpen
    #   tone mapping
    #   fxaa
    #   grain
    # present
    #
    def render(scene)
      @g_buffer.bind do |framebuffer|
        # Clear out old data
        GL.ClearColor(0.0, 0.0, 0.0, 1.0)
        GL.Clear(GL::COLOR_BUFFER_BIT | GL::DEPTH_BUFFER_BIT)

        GL.Viewport(0, 0, framebuffer.width, framebuffer.height)

        depth_prepass(framebuffer, scene)

        deferred_render_pass(framebuffer, scene)
      end

      @forward_render_target.bind do |framebuffer|
        forward_render_pass(framebuffer, scene)
      end

      # TODO: Blend deferred and forward render passes together

      # post_processing(framebuffer, scene)
    end

    def depth_prepass(framebuffer, scene)
      GL.Enable(GL::DEPTH_TEST)
      GL.Disable(GL::BLEND)

      scene.render_objects.each do |renderable|
        Renderer.model_manager.bind_model(renderable.model) do |model|
          GL::DrawArrays(GL::TRIANGLES, 0, model.meshes.sum { |m| m.vertices.size } / 3)
        end
      end

      GL.Enable(GL::BLEND)
      GL.Disable(GL::DEPTH_TEST)
    end

    def deferred_render_pass(framebuffer, scene)
      GL.Disable(GL::DEPTH_TEST)
      GL.Enable(GL::BLEND)

      Renderer.shader_manager.shader("g_buffer").bind do |shader|
        scene.render_objects.each do |renderable|
          Renderer.model_manager.bind_model(renderable.model) do |model|
            GL::DrawArrays(GL::TRIANGLES, 0, model.meshes.sum { |m| m.vertices.size } / 3)
          end
        end
      end

      GL.Disable(GL::BLEND)
      GL.Enable(GL::DEPTH_TEST)
    end

    def forward_render_pass(framebuffer, scene)
    end

    def post_processing(framebuffer, scene)
    end

    def present(x: 0, y: 0)
      GL.Viewport(x, y, @width, @height)
      GL.Disable(GL::DEPTH_TEST)
      GL.Enable(GL::BLEND)

      Renderer.shader_manager.shader("g_buffer").bind do |shader|
        # TODO: Render to screen
        # GL::DrawArrays(GL::TRIANGLES, 0, model.meshes.sum { |m| m.vertices.size } / 3)
      end
    end
  end
end
