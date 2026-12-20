enum AttackDirection {
  left('left', 'Kiri'),
  right('right', 'Kanan');

  final String code;
  final String label;

  const AttackDirection(this.code, this.label);
}

AttackDirection attackDirectionFromCode(String? code) =>
    code == AttackDirection.left.code
    ? AttackDirection.left
    : AttackDirection.right;
