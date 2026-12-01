#ifndef KANTO_BIND_REGISTER_TYPES_H
#define KANTO_BIND_REGISTER_TYPES_H

#include <godot_cpp/core/class_db.hpp>

using namespace godot;

void initialize_kanto_life_module(ModuleInitializationLevel p_level);
void uninitialize_kanto_life_module(ModuleInitializationLevel p_level);

#endif  // KANTO_BIND_REGISTER_TYPES_H
