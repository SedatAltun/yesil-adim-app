#if defined(_M_ARM64)
#include <vector>

namespace firebase {
class AppOptions;

class App {
 public:
  static App* Create(const AppOptions&, const char*);
  static App* GetInstance(const char*);
  static std::vector<App*> GetApps();
  static void RegisterLibrary(const char*, const char*, void*);
};

App* App::Create(const AppOptions&, const char*) { return nullptr; }
App* App::GetInstance(const char*) { return nullptr; }
std::vector<App*> App::GetApps() { return {}; }
void App::RegisterLibrary(const char*, const char*, void*) {}
}  // namespace firebase
#endif

