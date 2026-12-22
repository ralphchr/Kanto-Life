
#ifndef KANTO_DEQUE_DLL_TESTS_H
#define KANTO_DEQUE_DLL_TESTS_H

#include "../src/adt/deque.h"
#include "../src/adt/dll.h"

static void test_deque() {
    kanto::Deque<int> d;

    CHECK(d.empty() && d.size() == 0,
          "Deque starts empty");

    d.push_back(10);
    d.push_back(20);
    d.push_front(5);

    CHECK(d.size() == 3 &&
          d.front() == 5 &&
          d.back() == 20 &&
          d.at(1) == 10,
          "Deque inserts at both ends");

    CHECK(d.pop_front() == 5 &&
          d.pop_back() == 20 &&
          d.pop_front() == 10 &&
          d.empty(),
          "Deque removes from both ends");

    // Test resizing and wrap-around
    for (int i = 0; i < 100; ++i) {
        d.push_back(i);
    }

    bool order_ok = true;

    for (int i = 0; i < 50; ++i) {
        if (d.pop_front() != i) {
            order_ok = false;
        }
    }

    for (int i = 100; i < 150; ++i) {
        d.push_back(i);
    }

    for (int i = 50; i < 150; ++i) {
        if (d.pop_front() != i) {
            order_ok = false;
        }
    }

    CHECK(order_ok && d.empty(),
          "Deque grows and wraps correctly");

    // Test copy constructor
    d.push_back(42);

    kanto::Deque<int> copy(d);
    copy.push_back(99);

    CHECK(d.size() == 1 &&
          copy.size() == 2,
          "Deque copy constructor makes independent copy");

    d.clear();

    CHECK(d.empty(),
          "Deque clear empties the structure");

    // Test copy assignment
    kanto::Deque<int> assigned;
    assigned.push_back(-1);
    assigned = copy;

    CHECK(assigned.size() == 2 &&
          assigned.front() == 42 &&
          assigned.back() == 99,
          "Deque copy assignment preserves values");

    // Test mixed operations
    assigned.push_front(7);

    CHECK(assigned.pop_back() == 99 &&
          assigned.pop_front() == 7 &&
          assigned.pop_front() == 42,
          "Deque mixed operations preserve order");
}

static void test_circular_dll() {
    kanto::CircularDll<int> d;

    CHECK(d.empty() && d.size() == 0,
          "Circular DLL starts empty");

    // Test insertion
    d.insert_back(10);
    d.insert_back(20);
    d.insert_back(30);

    CHECK(d.size() == 3 &&
          d.current() == 10,
          "Circular DLL inserts in order");

    // Test backward wrap-around
    d.prev();

    CHECK(d.current() == 30,
          "Circular DLL prev wraps to last");

    // Test forward wrap-around
    d.next();

    CHECK(d.current() == 10,
          "Circular DLL next wraps to first");

    // Test offsets
    CHECK(d.at_offset(1) == 20 &&
          d.at_offset(2) == 30,
          "Circular DLL reads offsets correctly");

    // Test removing a middle node
    d.next();

    CHECK(d.remove_current() &&
          d.current() == 30 &&
          d.size() == 2,
          "Circular DLL removes middle node");

    // Test copy constructor
    kanto::CircularDll<int> copy(d);
    copy.insert_back(40);

    CHECK(d.size() == 2 &&
          copy.size() == 3,
          "Circular DLL copy is independent");

    // Test clear
    d.clear();

    CHECK(d.empty() &&
          !d.remove_current(),
          "Circular DLL clears and handles empty removal");

    // Test removing a single node
    kanto::CircularDll<int> single;
    single.insert_back(100);

    CHECK(single.remove_current() &&
          single.empty(),
          "Circular DLL removes its only node");

    // Test copy assignment
    kanto::CircularDll<int> assigned;
    assigned.insert_back(-1);
    assigned = copy;

    CHECK(assigned.size() == 3 &&
          assigned.current() == 30 &&
          assigned.at_offset(1) == 40 &&
          assigned.at_offset(2) == 10,
          "Circular DLL copy assignment preserves order");

    // Test removing the last inserted node
    assigned.next();

    CHECK(assigned.current() == 40,
          "Circular DLL next reaches last inserted node");

    CHECK(assigned.remove_current() &&
          assigned.size() == 2 &&
          assigned.current() == 10,
          "Circular DLL removes last node and updates current");

    // Test insertion order after navigating
    kanto::CircularDll<int> shelf;

    shelf.insert_back(10);
    shelf.insert_back(20);
    shelf.insert_back(30);

    shelf.next(); // Current moves from 10 to 20
    shelf.insert_back(40);

    CHECK(shelf.current() == 20 &&
          shelf.at_offset(1) == 30 &&
          shelf.at_offset(2) == 40 &&
          shelf.at_offset(3) == 10,
          "Circular DLL preserves insertion order after navigation");
}

#endif // KANTO_DEQUE_DLL_TESTS_H
