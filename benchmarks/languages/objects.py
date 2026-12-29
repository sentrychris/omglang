import bench


class Shape:
    def __init__(self, w):
        self.scale = 1
        self.w = w

    def area(self):
        return 0

    def scaled(self):
        return self.area() * self.scale


class Square(Shape):
    def area(self):
        return self.w * self.w


class Strip(Shape):
    def __init__(self, w):
        super().__init__(w)
        self.scale = 2

    def area(self):
        return self.w * 3


def run(n):
    shapes = []
    for i in range(100):
        if i % 2 == 0:
            shapes.append(Square(i))
        else:
            shapes.append(Strip(i))
    total = 0
    for i in range(n):
        total += shapes[i % 100].scaled()
    return total


bench.finish(run(bench.size(1500000)))
