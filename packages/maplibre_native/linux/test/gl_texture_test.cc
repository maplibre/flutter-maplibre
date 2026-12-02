// Checks GlTexture of the Linux plugin outside Flutter: the GPU IDs from an
// EGL context like Flutter's on a real GTK window's display, a Vulkan device
// on that GPU, and a ring of Vulkan images with opaque-fd memory, as the C
// library exports them, that populate imports. As in Flutter, populate runs
// in an EGL context of its own that shares nothing with GDK's. Vulkan clears
// a slot to a color, Present hands its file descriptor over, and the texture
// that populate returns is read back in that context. Run it with
// run_gl_texture_test.sh.
#define VK_NO_PROTOTYPES
#include <vulkan/vulkan.h>
#include <epoxy/egl.h>
#include <epoxy/gl.h>
#include <gdk/gdkx.h>
#include <flutter_linux/flutter_linux.h>
#include <gtk/gtk.h>

#include <dlfcn.h>
#include <unistd.h>

#include <cstdio>
#include <cstring>
#include <string>
#include <vector>

#include "gl_texture.h"

// Stand-ins for the Flutter functions the plugin calls.
G_DEFINE_INTERFACE(FlTexture, fl_texture, G_TYPE_OBJECT)
static void fl_texture_default_init(FlTextureInterface*) {}

static void fl_texture_gl_texture_iface_init(FlTextureInterface*) {}
G_DEFINE_TYPE_WITH_CODE(FlTextureGL, fl_texture_gl, G_TYPE_OBJECT,
                        G_IMPLEMENT_INTERFACE(fl_texture_get_type(),
                                              fl_texture_gl_texture_iface_init))
static void fl_texture_gl_class_init(FlTextureGLClass*) {}
static void fl_texture_gl_init(FlTextureGL*) {}

static FlTexture* g_registered = nullptr;
static int g_frames_available = 0;

gboolean fl_texture_registrar_register_texture(FlTextureRegistrar*,
                                               FlTexture* texture) {
  g_registered = texture;
  return TRUE;
}
gboolean fl_texture_registrar_mark_texture_frame_available(FlTextureRegistrar*,
                                                           FlTexture*) {
  ++g_frames_available;
  return TRUE;
}
gboolean fl_texture_registrar_unregister_texture(FlTextureRegistrar*,
                                                 FlTexture*) {
  g_registered = nullptr;
  return TRUE;
}
int64_t fl_texture_get_id(FlTexture*) { return 1; }

using maplibre_native::GlDevice;
using maplibre_native::GlTexture;

static int g_failures = 0;
#define CHECK(condition, ...)                \
  do {                                       \
    if (!(condition)) {                      \
      std::printf("FAIL: " __VA_ARGS__);     \
      std::printf("\n");                     \
      ++g_failures;                          \
    }                                        \
  } while (0)

// A Vulkan device on the GPU with |device_uuid| and its graphics queue, with
// VK_KHR_external_memory_fd, as the C library creates it.
struct TestDevice {
  PFN_vkGetInstanceProcAddr get_instance_proc_addr = nullptr;
  PFN_vkGetDeviceProcAddr get_device_proc_addr = nullptr;
  VkInstance instance = VK_NULL_HANDLE;
  VkPhysicalDevice physical_device = VK_NULL_HANDLE;
  VkDevice device = VK_NULL_HANDLE;
  VkQueue queue = VK_NULL_HANDLE;
  uint32_t queue_family_index = 0;

  bool Create(const uint8_t device_uuid[VK_UUID_SIZE]) {
    void* loader = dlopen("libvulkan.so.1", RTLD_NOW | RTLD_LOCAL);
    if (loader == nullptr) return false;
    get_instance_proc_addr = reinterpret_cast<PFN_vkGetInstanceProcAddr>(
        dlsym(loader, "vkGetInstanceProcAddr"));
    auto create_instance = reinterpret_cast<PFN_vkCreateInstance>(
        get_instance_proc_addr(VK_NULL_HANDLE, "vkCreateInstance"));
    VkApplicationInfo application{VK_STRUCTURE_TYPE_APPLICATION_INFO};
    application.apiVersion = VK_API_VERSION_1_1;
    VkInstanceCreateInfo instance_info{VK_STRUCTURE_TYPE_INSTANCE_CREATE_INFO};
    instance_info.pApplicationInfo = &application;
    if (create_instance(&instance_info, nullptr, &instance) != VK_SUCCESS) {
      return false;
    }
#define LOAD_INSTANCE(name) \
  auto name =               \
      reinterpret_cast<PFN_##name>(get_instance_proc_addr(instance, #name))
    LOAD_INSTANCE(vkEnumeratePhysicalDevices);
    LOAD_INSTANCE(vkGetPhysicalDeviceProperties2);
    LOAD_INSTANCE(vkGetPhysicalDeviceQueueFamilyProperties);
    LOAD_INSTANCE(vkCreateDevice);
    LOAD_INSTANCE(vkGetDeviceQueue);
#undef LOAD_INSTANCE
    get_device_proc_addr = reinterpret_cast<PFN_vkGetDeviceProcAddr>(
        get_instance_proc_addr(instance, "vkGetDeviceProcAddr"));
    uint32_t count = 0;
    vkEnumeratePhysicalDevices(instance, &count, nullptr);
    std::vector<VkPhysicalDevice> devices(count);
    vkEnumeratePhysicalDevices(instance, &count, devices.data());
    for (VkPhysicalDevice candidate : devices) {
      VkPhysicalDeviceIDProperties id{
          VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_ID_PROPERTIES};
      VkPhysicalDeviceProperties2 properties{
          VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_PROPERTIES_2};
      properties.pNext = &id;
      vkGetPhysicalDeviceProperties2(candidate, &properties);
      if (std::memcmp(id.deviceUUID, device_uuid, VK_UUID_SIZE) == 0) {
        physical_device = candidate;
      }
    }
    if (physical_device == VK_NULL_HANDLE) return false;
    uint32_t family_count = 0;
    vkGetPhysicalDeviceQueueFamilyProperties(physical_device, &family_count,
                                             nullptr);
    std::vector<VkQueueFamilyProperties> families(family_count);
    vkGetPhysicalDeviceQueueFamilyProperties(physical_device, &family_count,
                                             families.data());
    while (queue_family_index < family_count &&
           (families[queue_family_index].queueFlags & VK_QUEUE_GRAPHICS_BIT) ==
               0) {
      ++queue_family_index;
    }
    const float priority = 1.0f;
    VkDeviceQueueCreateInfo queue_info{
        VK_STRUCTURE_TYPE_DEVICE_QUEUE_CREATE_INFO};
    queue_info.queueFamilyIndex = queue_family_index;
    queue_info.queueCount = 1;
    queue_info.pQueuePriorities = &priority;
    const char* extensions[] = {VK_KHR_EXTERNAL_MEMORY_FD_EXTENSION_NAME};
    VkDeviceCreateInfo device_info{VK_STRUCTURE_TYPE_DEVICE_CREATE_INFO};
    device_info.queueCreateInfoCount = 1;
    device_info.pQueueCreateInfos = &queue_info;
    device_info.enabledExtensionCount = 1;
    device_info.ppEnabledExtensionNames = extensions;
    if (vkCreateDevice(physical_device, &device_info, nullptr, &device) !=
        VK_SUCCESS) {
      return false;
    }
    vkGetDeviceQueue(device, queue_family_index, 0, &queue);
    return true;
  }

};

static TestDevice g_device;

// A ring image with exported memory, as the C library allocates one.
struct TestImage {
  VkImage image = VK_NULL_HANDLE;
  VkDeviceMemory memory = VK_NULL_HANDLE;
  // Owned by the image, as the session owns the frame's descriptor.
  int fd = -1;
  uint64_t size = 0;
};

static bool CreateImage(uint32_t width, uint32_t height, TestImage* out) {
  VkDevice device = g_device.device;
#define LOAD(name) \
  auto name = reinterpret_cast<PFN_##name>(g_device.get_device_proc_addr(device, #name))
  LOAD(vkCreateImage);
  LOAD(vkGetImageMemoryRequirements);
  LOAD(vkAllocateMemory);
  LOAD(vkBindImageMemory);
  LOAD(vkGetMemoryFdKHR);
#undef LOAD
  auto vkGetPhysicalDeviceMemoryProperties =
      reinterpret_cast<PFN_vkGetPhysicalDeviceMemoryProperties>(
          g_device.get_instance_proc_addr(
              g_device.instance, "vkGetPhysicalDeviceMemoryProperties"));
  const auto handle_type = VK_EXTERNAL_MEMORY_HANDLE_TYPE_OPAQUE_FD_BIT;
  VkExternalMemoryImageCreateInfo external{
      VK_STRUCTURE_TYPE_EXTERNAL_MEMORY_IMAGE_CREATE_INFO};
  external.handleTypes = handle_type;
  VkImageCreateInfo image_info{VK_STRUCTURE_TYPE_IMAGE_CREATE_INFO};
  image_info.pNext = &external;
  image_info.imageType = VK_IMAGE_TYPE_2D;
  image_info.format = VK_FORMAT_R8G8B8A8_UNORM;
  image_info.extent = {width, height, 1};
  image_info.mipLevels = 1;
  image_info.arrayLayers = 1;
  image_info.samples = VK_SAMPLE_COUNT_1_BIT;
  image_info.tiling = VK_IMAGE_TILING_OPTIMAL;
  image_info.usage = VK_IMAGE_USAGE_COLOR_ATTACHMENT_BIT |
                     VK_IMAGE_USAGE_SAMPLED_BIT |
                     VK_IMAGE_USAGE_TRANSFER_DST_BIT;
  image_info.initialLayout = VK_IMAGE_LAYOUT_UNDEFINED;
  if (vkCreateImage(device, &image_info, nullptr, &out->image) != VK_SUCCESS) {
    return false;
  }
  VkMemoryRequirements requirements{};
  vkGetImageMemoryRequirements(device, out->image, &requirements);
  VkPhysicalDeviceMemoryProperties properties{};
  vkGetPhysicalDeviceMemoryProperties(g_device.physical_device, &properties);
  uint32_t memory_type = UINT32_MAX;
  for (uint32_t i = 0; i < properties.memoryTypeCount; ++i) {
    if ((requirements.memoryTypeBits & (1u << i)) == 0) continue;
    const bool device_local = (properties.memoryTypes[i].propertyFlags &
                               VK_MEMORY_PROPERTY_DEVICE_LOCAL_BIT) != 0;
    if (memory_type == UINT32_MAX || device_local) memory_type = i;
    if (device_local) break;
  }
  VkMemoryDedicatedAllocateInfo dedicated{
      VK_STRUCTURE_TYPE_MEMORY_DEDICATED_ALLOCATE_INFO};
  dedicated.image = out->image;
  VkExportMemoryAllocateInfo export_info{
      VK_STRUCTURE_TYPE_EXPORT_MEMORY_ALLOCATE_INFO};
  export_info.pNext = &dedicated;
  export_info.handleTypes = handle_type;
  VkMemoryAllocateInfo allocate{VK_STRUCTURE_TYPE_MEMORY_ALLOCATE_INFO};
  allocate.pNext = &export_info;
  allocate.allocationSize = requirements.size;
  allocate.memoryTypeIndex = memory_type;
  if (memory_type == UINT32_MAX ||
      vkAllocateMemory(device, &allocate, nullptr, &out->memory) !=
          VK_SUCCESS ||
      vkBindImageMemory(device, out->image, out->memory, 0) != VK_SUCCESS) {
    return false;
  }
  VkMemoryGetFdInfoKHR fd_info{VK_STRUCTURE_TYPE_MEMORY_GET_FD_INFO_KHR};
  fd_info.memory = out->memory;
  fd_info.handleType = handle_type;
  out->size = requirements.size;
  return vkGetMemoryFdKHR(device, &fd_info, &out->fd) == VK_SUCCESS;
}

static std::vector<TestImage> CreateRing(uint32_t width, uint32_t height) {
  std::vector<TestImage> ring(3);
  for (auto& image : ring) {
    if (!CreateImage(width, height, &image)) {
      std::printf("FAIL: creating an exportable image\n");
    }
  }
  return ring;
}

// Presents |slot| of |images|, the ring numbered |ring|, as Dart does.
static bool Present(GlTexture* texture, uint32_t ring,
                    const std::vector<TestImage>& images, uint32_t slot,
                    uint32_t width, uint32_t height, std::string* error) {
  const TestImage& image = images[slot];
  return texture->Present(ring, slot, image.fd, image.size, true, width,
                          height, error);
}

// Clears |image| to |rgba| and leaves it in the general layout, as a session
// would leave a frame.
static bool ClearImage(VkImage image, const float rgba[4]) {
  VkDevice device = g_device.device;
#define LOAD(name) \
  auto name = reinterpret_cast<PFN_##name>(g_device.get_device_proc_addr(device, #name))
  LOAD(vkCreateCommandPool);
  LOAD(vkDestroyCommandPool);
  LOAD(vkAllocateCommandBuffers);
  LOAD(vkBeginCommandBuffer);
  LOAD(vkEndCommandBuffer);
  LOAD(vkCmdPipelineBarrier);
  LOAD(vkCmdClearColorImage);
  LOAD(vkQueueSubmit);
  LOAD(vkQueueWaitIdle);
#undef LOAD
  VkCommandPoolCreateInfo pool_info{VK_STRUCTURE_TYPE_COMMAND_POOL_CREATE_INFO};
  pool_info.queueFamilyIndex = g_device.queue_family_index;
  VkCommandPool pool;
  if (vkCreateCommandPool(device, &pool_info, nullptr, &pool) != VK_SUCCESS) {
    return false;
  }
  VkCommandBufferAllocateInfo allocate{
      VK_STRUCTURE_TYPE_COMMAND_BUFFER_ALLOCATE_INFO};
  allocate.commandPool = pool;
  allocate.level = VK_COMMAND_BUFFER_LEVEL_PRIMARY;
  allocate.commandBufferCount = 1;
  VkCommandBuffer commands;
  vkAllocateCommandBuffers(device, &allocate, &commands);
  VkCommandBufferBeginInfo begin{VK_STRUCTURE_TYPE_COMMAND_BUFFER_BEGIN_INFO};
  vkBeginCommandBuffer(commands, &begin);
  VkImageMemoryBarrier barrier{VK_STRUCTURE_TYPE_IMAGE_MEMORY_BARRIER};
  barrier.srcQueueFamilyIndex = VK_QUEUE_FAMILY_IGNORED;
  barrier.dstQueueFamilyIndex = VK_QUEUE_FAMILY_IGNORED;
  barrier.image = image;
  barrier.subresourceRange = {VK_IMAGE_ASPECT_COLOR_BIT, 0, 1, 0, 1};
  barrier.oldLayout = VK_IMAGE_LAYOUT_UNDEFINED;
  barrier.newLayout = VK_IMAGE_LAYOUT_GENERAL;
  barrier.dstAccessMask = VK_ACCESS_TRANSFER_WRITE_BIT;
  vkCmdPipelineBarrier(commands, VK_PIPELINE_STAGE_TOP_OF_PIPE_BIT,
                       VK_PIPELINE_STAGE_TRANSFER_BIT, 0, 0, nullptr, 0,
                       nullptr, 1, &barrier);
  VkClearColorValue color{};
  std::memcpy(color.float32, rgba, sizeof(color.float32));
  vkCmdClearColorImage(commands, image, VK_IMAGE_LAYOUT_GENERAL, &color, 1,
                       &barrier.subresourceRange);
  barrier.oldLayout = VK_IMAGE_LAYOUT_GENERAL;
  barrier.srcAccessMask = VK_ACCESS_TRANSFER_WRITE_BIT;
  barrier.dstAccessMask = VK_ACCESS_MEMORY_READ_BIT;
  vkCmdPipelineBarrier(commands, VK_PIPELINE_STAGE_TRANSFER_BIT,
                       VK_PIPELINE_STAGE_ALL_COMMANDS_BIT, 0, 0, nullptr, 0,
                       nullptr, 1, &barrier);
  vkEndCommandBuffer(commands);
  VkSubmitInfo submit{VK_STRUCTURE_TYPE_SUBMIT_INFO};
  submit.commandBufferCount = 1;
  submit.pCommandBuffers = &commands;
  const bool ok =
      vkQueueSubmit(g_device.queue, 1, &submit, VK_NULL_HANDLE) ==
          VK_SUCCESS &&
      vkQueueWaitIdle(g_device.queue) == VK_SUCCESS;
  vkDestroyCommandPool(device, pool, nullptr);
  return ok;
}

// Flutter's render context as FlOpenGLManager creates it: an EGL context on
// the window's display that requests OpenGL ES 2 and shares nothing.
struct FlutterContext {
  EGLDisplay display = EGL_NO_DISPLAY;
  EGLContext context = EGL_NO_CONTEXT;

  bool Create() {
    display = eglGetPlatformDisplayEXT(
        EGL_PLATFORM_X11_EXT,
        gdk_x11_display_get_xdisplay(gdk_display_get_default()), nullptr);
    if (display == EGL_NO_DISPLAY || !eglInitialize(display, nullptr, nullptr)) {
      return false;
    }
    const EGLint config_attributes[] = {
        EGL_RED_SIZE,   8, EGL_GREEN_SIZE,   8, EGL_BLUE_SIZE, 8,
        EGL_ALPHA_SIZE, 8, EGL_DEPTH_SIZE,   8, EGL_STENCIL_SIZE, 8,
        EGL_NONE};
    EGLConfig config = nullptr;
    EGLint count = 0;
    eglChooseConfig(display, config_attributes, &config, 1, &count);
    const EGLint context_attributes[] = {EGL_CONTEXT_CLIENT_VERSION, 2,
                                         EGL_NONE};
    context = eglCreateContext(display, config, EGL_NO_CONTEXT,
                               context_attributes);
    return context != EGL_NO_CONTEXT;
  }

  bool MakeCurrent() {
    return eglMakeCurrent(display, EGL_NO_SURFACE, EGL_NO_SURFACE, context) ==
           EGL_TRUE;
  }
};

static FlutterContext g_flutter;

// Calls populate of |texture| as Flutter's raster thread does.
static bool Populate(FlTexture* texture, uint32_t* name, uint32_t* width,
                     uint32_t* height) {
  uint32_t target = 0;
  GError* error = nullptr;
  const gboolean ok =
      FL_TEXTURE_GL_GET_CLASS(texture)->populate(FL_TEXTURE_GL(texture),
                                                 &target, name, width, height,
                                                 &error);
  // Flutter's engine reads the error whenever populate fails.
  const bool error_set = error != nullptr;
  g_clear_error(&error);
  if (!ok) {
    CHECK(error_set, "populate failed without an error");
    return false;
  }
  CHECK(target == GL_TEXTURE_2D, "target");
  return true;
}

// What Flutter would sample: populate's texture, read back in Flutter's
// context.
static bool ReadShown(uint32_t* width, uint32_t* height, uint8_t out[4]) {
  if (g_registered == nullptr) return false;
  uint32_t name = 0;
  *width = *height = 0;
  if (!Populate(g_registered, &name, width, height)) return false;
  GLuint framebuffer;
  glGenFramebuffers(1, &framebuffer);
  glBindFramebuffer(GL_FRAMEBUFFER, framebuffer);
  glFramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D,
                         name, 0);
  glReadPixels(static_cast<GLint>(*width / 2), static_cast<GLint>(*height / 2),
               1, 1, GL_RGBA, GL_UNSIGNED_BYTE, out);
  glBindFramebuffer(GL_FRAMEBUFFER, 0);
  glDeleteFramebuffers(1, &framebuffer);
  return glGetError() == GL_NO_ERROR;
}

static bool IsColor(const uint8_t pixel[4], uint8_t r, uint8_t g, uint8_t b) {
  return pixel[0] == r && pixel[1] == g && pixel[2] == b && pixel[3] == 255;
}

int main(int argc, char** argv) {
  // The stand-in for Flutter's context is an X11 EGL context, so GDK must use
  // X11 too, also in a Wayland session (XWayland).
  gdk_set_allowed_backends("x11");
  gtk_init(&argc, &argv);
  GtkWidget* window = gtk_window_new(GTK_WINDOW_TOPLEVEL);
  gtk_window_set_default_size(GTK_WINDOW(window), 200, 100);
  gtk_widget_show(window);
  while (gtk_events_pending()) gtk_main_iteration();

  std::string error;
  auto gl = GlDevice::Create(reinterpret_cast<FlView*>(window), &error);
  if (!gl) {
    std::printf("FAIL: GlDevice::Create: %s\n", error.c_str());
    return 1;
  }
  if (!g_device.Create(gl->device_uuid().bytes)) {
    std::printf("FAIL: no Vulkan device on OpenGL's GPU\n");
    return 1;
  }
  if (!g_flutter.Create() || !g_flutter.MakeCurrent()) {
    std::printf("FAIL: creating the stand-in for Flutter's EGL context\n");
    return 1;
  }
  std::printf("Flutter's context: %s | %s\n", glGetString(GL_RENDERER),
              glGetString(GL_VERSION));

  auto texture = GlTexture::Create(nullptr, gl.get(), &error);
  if (!texture) {
    std::printf("FAIL: GlTexture::Create: %s\n", error.c_str());
    return 1;
  }
  CHECK(texture->id() == 1, "texture id");
  for (uint32_t slot = 0; slot < 3; ++slot) {
    CHECK(!texture->SlotInUse(slot), "slot %u in use before a frame", slot);
  }

  uint32_t width, height;
  uint8_t pixel[4];
  CHECK(ReadShown(&width, &height, pixel), "populate before the first frame");
  CHECK(width == 1 && height == 1 && pixel[3] == 0,
        "transparent placeholder before the first frame");

  auto ring = CreateRing(64, 32);
  const float red[4] = {1, 0, 0, 1};
  const float green[4] = {0, 1, 0, 1};
  const float blue[4] = {0, 0, 1, 1};
  CHECK(ClearImage(ring[1].image, red), "clear red");
  CHECK(Present(texture.get(), 0, ring, 1, 64, 32, &error), "present: %s",
        error.c_str());
  CHECK(texture->SlotInUse(1), "the front slot is in use");
  CHECK(ReadShown(&width, &height, pixel), "read after present");
  std::printf("shown %ux%u: %d %d %d %d\n", width, height, pixel[0], pixel[1],
              pixel[2], pixel[3]);
  CHECK(width == 64 && height == 32, "size");
  CHECK(IsColor(pixel, 255, 0, 0), "red frame");

  // The shown slot stays in use after the next present, until Flutter has
  // moved on and its draws are done.
  CHECK(ClearImage(ring[2].image, green), "clear green");
  CHECK(Present(texture.get(), 0, ring, 2, 64, 32, &error),
        "present green: %s", error.c_str());
  CHECK(texture->SlotInUse(1), "the shown slot is in use");
  CHECK(!texture->SlotInUse(0), "the free slot is not in use");
  CHECK(ReadShown(&width, &height, pixel), "read green");
  CHECK(IsColor(pixel, 0, 255, 0), "green frame: %d %d %d", pixel[0],
        pixel[1], pixel[2]);
  CHECK(ClearImage(ring[0].image, blue), "clear blue");
  CHECK(Present(texture.get(), 0, ring, 0, 64, 32, &error),
        "present blue: %s", error.c_str());
  CHECK(ReadShown(&width, &height, pixel), "read blue");
  CHECK(IsColor(pixel, 0, 0, 255), "blue frame: %d %d %d", pixel[0], pixel[1],
        pixel[2]);
  // Populate waited for the fence of the slot before last.
  CHECK(!texture->SlotInUse(1), "a slot two frames back is free");
  CHECK(texture->SlotInUse(0), "the shown slot is in use");

  // A slot that was imported before shows its new content without a new
  // import, and is free once it is neither the front nor the shown slot.
  CHECK(ClearImage(ring[1].image, blue), "clear slot 1 blue");
  CHECK(Present(texture.get(), 0, ring, 1, 64, 32, &error),
        "present slot 1 again: %s", error.c_str());
  CHECK(ReadShown(&width, &height, pixel), "read slot 1 again");
  CHECK(IsColor(pixel, 0, 0, 255), "slot 1 blue: %d %d %d", pixel[0],
        pixel[1], pixel[2]);
  CHECK(Present(texture.get(), 0, ring, 2, 64, 32, &error),
        "present green again: %s", error.c_str());
  CHECK(!texture->SlotInUse(0), "a slot no longer front or shown is free");
  CHECK(ReadShown(&width, &height, pixel), "read green again");
  CHECK(IsColor(pixel, 0, 255, 0), "green again: %d %d %d", pixel[0], pixel[1],
        pixel[2]);

  // A new ring, as after a resize, replaces the slots; Flutter's next
  // populate deletes the old ones.
  auto resized = CreateRing(128, 48);
  CHECK(ClearImage(resized[2].image, red), "clear red after resize");
  CHECK(Present(texture.get(), 1, resized, 2, 128, 48, &error),
        "present after resize: %s", error.c_str());
  CHECK(!texture->SlotInUse(0), "a slot of the new ring is free");
  CHECK(ReadShown(&width, &height, pixel), "read after resize");
  std::printf("shown %ux%u: %d %d %d %d\n", width, height, pixel[0], pixel[1],
              pixel[2], pixel[3]);
  CHECK(width == 128 && height == 48, "resized size");
  CHECK(IsColor(pixel, 255, 0, 0), "red frame after resize");
  CHECK(g_frames_available == 6, "frames marked available: %d",
        g_frames_available);
  CHECK(!texture->Present(1, 99, resized[0].fd, resized[0].size, true, 128, 48,
                          &error),
        "present of an impossible slot");
  CHECK(!texture->SlotInUse(3), "a missing slot is not in use");

  // A disposed texture's objects go with the populate of another texture.
  texture.reset();
  CHECK(g_registered == nullptr, "unregistered");
  auto other = GlTexture::Create(nullptr, gl.get(), &error);
  CHECK(other != nullptr, "second texture: %s", error.c_str());
  if (other) {
    auto small = CreateRing(16, 16);
    CHECK(ClearImage(small[0].image, green), "clear other");
    CHECK(Present(other.get(), 0, small, 0, 16, 16, &error),
          "present other: %s", error.c_str());
    CHECK(ReadShown(&width, &height, pixel), "read other");
    CHECK(IsColor(pixel, 0, 255, 0), "other texture green");
    other.reset();
  }
  CHECK(glGetError() == GL_NO_ERROR, "OpenGL errors in Flutter's context");

  std::printf(g_failures == 0 ? "PASS\n" : "%d FAILURES\n", g_failures);
  return g_failures == 0 ? 0 : 1;
}
