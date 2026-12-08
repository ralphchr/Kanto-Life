#ifndef KANTO_ADT_FIXED_ARRAY_H
#define KANTO_ADT_FIXED_ARRAY_H

#include <cassert>

namespace kanto {

// 1D fixed-size array used for Bunot-Bunot board slots and fixed-size tables.
template <typename T>
class FixedArray {
public:
    // O(n): allocates a fixed-size array of count default-initialized elements.
    explicit FixedArray(int count = 0)
        : data_(count > 0 ? new T[count]() : nullptr),
          size_(count > 0 ? count : 0) {}

    // O(n): allocates a fixed-size array and fills every slot with initial_value.
    FixedArray(int count, const T& initial_value)
        : data_(count > 0 ? new T[count]() : nullptr),
          size_(count > 0 ? count : 0) {
        fill(initial_value);
    }

    // O(n): releases the underlying array.
    ~FixedArray() {
        delete[] data_;
    }

    // O(n): deep-copies another FixedArray.
    FixedArray(const FixedArray& other)
        : data_(other.size_ > 0 ? new T[other.size_]() : nullptr),
          size_(other.size_) {
        for (int i = 0; i < size_; ++i) {
            data_[i] = other.data_[i];
        }
    }

    // O(n): copy-assigns from another FixedArray.
    FixedArray& operator=(const FixedArray& other) {
        if (this == &other) {
            return *this;
        }
        T* next = other.size_ > 0 ? new T[other.size_]() : nullptr;
        for (int i = 0; i < other.size_; ++i) {
            next[i] = other.data_[i];
        }
        delete[] data_;
        data_ = next;
        size_ = other.size_;
        return *this;
    }

    // O(1): returns true if index is within [0, size).
    bool in_range(int index) const {
        return index >= 0 && index < size_;
    }

    // O(1): compatibility with callers using the original bounds check.
    bool in_bounds(int index) const {
        return in_range(index);
    }

    // O(1): copies element at index into out; returns false if out of bounds.
    bool get(int index, T& out) const {
        if (!in_bounds(index)) {
            return false;
        }
        out = data_[index];
        return true;
    }

    // O(1): writes value to index; returns false if out of bounds.
    bool set(int index, const T& value) {
        if (!in_bounds(index)) {
            return false;
        }
        data_[index] = value;
        return true;
    }

    // O(1): returns a reference to element at index (precondition: in_bounds(index)).
    T& at(int index) {
        assert(in_bounds(index));
        return data_[index];
    }

    // O(1): returns a const reference to element at index (precondition: in_bounds(index)).
    const T& at(int index) const {
        assert(in_bounds(index));
        return data_[index];
    }

    // O(1): indexed access to a mutable element.
    T& operator[](int index) { return at(index); }

    // O(1): indexed access to a const element.
    const T& operator[](int index) const { return at(index); }

    // O(n): assigns value to every element in the array.
    void fill(const T& value) {
        for (int i = 0; i < size_; ++i) {
            data_[i] = value;
        }
    }

    // O(1): returns the fixed number of elements.
    int size() const {
        return size_;
    }

private:
    T* data_;
    int size_;
};

// 2D fixed-size grid stored in contiguous row-major order, used for the 7x13 Patintero court.
template <typename T>
class Grid {
public:
    // O(r * c): allocates a fixed rows x cols grid of default-initialized cells.
    Grid(int rows = 0, int cols = 0)
        : data_((rows > 0 && cols > 0) ? new T[rows * cols]() : nullptr),
          rows_((rows > 0 && cols > 0) ? rows : 0),
          cols_((rows > 0 && cols > 0) ? cols : 0) {}

    // O(r * c): allocates a fixed rows x cols grid filled with initial_value.
    Grid(int rows, int cols, const T& initial_value)
        : data_((rows > 0 && cols > 0) ? new T[rows * cols]() : nullptr),
          rows_((rows > 0 && cols > 0) ? rows : 0),
          cols_((rows > 0 && cols > 0) ? cols : 0) {
        fill(initial_value);
    }

    // O(r * c): releases the underlying row-major array.
    ~Grid() {
        delete[] data_;
    }

    // O(r * c): deep-copies another Grid.
    Grid(const Grid& other)
        : data_(other.size() > 0 ? new T[other.size()]() : nullptr),
          rows_(other.rows_),
          cols_(other.cols_) {
        const int total = size();
        for (int i = 0; i < total; ++i) {
            data_[i] = other.data_[i];
        }
    }

    // O(r * c): copy-assigns from another Grid.
    Grid& operator=(const Grid& other) {
        if (this == &other) {
            return *this;
        }
        const int total = other.size();
        T* next = total > 0 ? new T[total]() : nullptr;
        for (int i = 0; i < total; ++i) {
            next[i] = other.data_[i];
        }
        delete[] data_;
        data_ = next;
        rows_ = other.rows_;
        cols_ = other.cols_;
        return *this;
    }

    // O(1): returns true if (row, col) is inside [0, rows) x [0, cols).
    bool in_bounds(int row, int col) const {
        return row >= 0 && row < rows_ && col >= 0 && col < cols_;
    }

    // O(1): copies cell (row, col) into out; returns false if out of bounds.
    bool get(int row, int col, T& out) const {
        if (!in_bounds(row, col)) {
            return false;
        }
        out = data_[row * cols_ + col];
        return true;
    }

    // O(1): writes value to cell (row, col); returns false if out of bounds.
    bool set(int row, int col, const T& value) {
        if (!in_bounds(row, col)) {
            return false;
        }
        data_[row * cols_ + col] = value;
        return true;
    }

    // O(1): returns a reference to cell (row, col) (precondition: in_bounds(row, col)).
    T& at(int row, int col) {
        assert(in_bounds(row, col));
        return data_[row * cols_ + col];
    }

    // O(1): returns a const reference to cell (row, col) (precondition: in_bounds(row, col)).
    const T& at(int row, int col) const {
        assert(in_bounds(row, col));
        return data_[row * cols_ + col];
    }

    // O(r * c): assigns value to every cell in the grid.
    void fill(const T& value) {
        const int total = size();
        for (int i = 0; i < total; ++i) {
            data_[i] = value;
        }
    }

    // O(1): returns the number of rows.
    int rows() const {
        return rows_;
    }

    // O(1): returns the number of columns.
    int cols() const {
        return cols_;
    }

    // O(1): returns the total number of cells (rows * cols).
    int size() const {
        return rows_ * cols_;
    }

private:
    T* data_;
    int rows_;
    int cols_;
};

}  // namespace kanto

#endif  // KANTO_ADT_FIXED_ARRAY_H
