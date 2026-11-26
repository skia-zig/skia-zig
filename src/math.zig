pub const point = @import("math/point.zig");
pub const rect = @import("math/rect.zig");
pub const matrix = @import("math/matrix.zig");

pub const Scalar = point.Scalar;
pub const IPoint = point.IPoint;
pub const IVector = point.IVector;
pub const Point = point.Point;
pub const Vector = point.Vector;
pub const Point3 = point.Point3;
pub const Vector3 = point.Vector3;
pub const ISize = point.ISize;
pub const Size = point.Size;
pub const RSXform = point.RSXform;

pub const IRect = rect.IRect;
pub const Rect = rect.Rect;
pub const RRect = rect.RRect;

pub const ScaleToFit = matrix.ScaleToFit;
pub const Matrix = matrix.Matrix;
pub const M44 = matrix.M44;

pub const degreesToRadians = point.degreesToRadians;
pub const radiansToDegrees = point.radiansToDegrees;
pub const scalarNearlyZero = point.scalarNearlyZero;
pub const scalarNearlyEqual = point.scalarNearlyEqual;
pub const scalarInterp = point.scalarInterp;
