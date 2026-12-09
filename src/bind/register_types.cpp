#include "register_types.h"

#include <gdextension_interface.h>
#include <godot_cpp/core/defs.hpp>
#include <godot_cpp/godot.hpp>

#include "adt_lab.h"
#include "kanto_game_state.h"
#include "bunot_session.h"
#include "patintero_session.h"
#include "pogs_album_view.h"
#include "pogs_session.h"
#include "store_session.h"

using namespace godot;

void initialize_kanto_life_module(ModuleInitializationLevel p_level) {
    if (p_level != MODULE_INITIALIZATION_LEVEL_SCENE) {
        return;
    }
    ClassDB::register_class<AdtLab>();
    ClassDB::register_class<KantoGameState>();
    ClassDB::register_class<BunotSession>();
    ClassDB::register_class<PatinteroSession>();
    ClassDB::register_class<PogsSession>();
    ClassDB::register_class<PogsAlbumView>();
    ClassDB::register_class<StoreSession>();
}

void uninitialize_kanto_life_module(ModuleInitializationLevel p_level) {
    if (p_level != MODULE_INITIALIZATION_LEVEL_SCENE) {
        return;
    }
}

extern "C" {
GDExtensionBool GDE_EXPORT kanto_life_library_init(
    GDExtensionInterfaceGetProcAddress p_get_proc_address,
    const GDExtensionClassLibraryPtr p_library,
    GDExtensionInitialization* r_initialization) {
    godot::GDExtensionBinding::InitObject init_obj(
        p_get_proc_address, p_library, r_initialization);

    init_obj.register_initializer(initialize_kanto_life_module);
    init_obj.register_terminator(uninitialize_kanto_life_module);
    init_obj.set_minimum_library_initialization_level(
        MODULE_INITIALIZATION_LEVEL_SCENE);

    return init_obj.init();
}
}
