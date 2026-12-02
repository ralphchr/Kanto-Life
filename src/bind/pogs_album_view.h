#ifndef KANTO_BIND_POGS_ALBUM_VIEW_H
#define KANTO_BIND_POGS_ALBUM_VIEW_H

#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/array.hpp>

#include "../rules/pogs_album.h"
#include "kanto_game_state.h"

namespace godot {

// Godot-facing wrapper around C++ PogAlbum (AVL keyed by design id 1..30).
class PogsAlbumView : public RefCounted {
    GDCLASS(PogsAlbumView, RefCounted);

protected:
    static void _bind_methods();

public:
    void bind_game_state(const Ref<KantoGameState>& p_game_state);
    void stamp(int p_design_id);
    void seed_demo_unlocked();
    bool has_design(int p_design_id) const;
    int get_count() const;
    int get_total() const;
    int get_tree_height() const;
    Array get_page(int p_page_index, int p_page_size) const;

private:
    Ref<KantoGameState> game_state_;
    kanto::PogAlbum standalone_album_;

    const kanto::PogAlbum& active_album() const;
};

}  // namespace godot

#endif  // KANTO_BIND_POGS_ALBUM_VIEW_H
