using Godot;

namespace GameJam;

public partial class GameManager : Node
{
	[Signal]
	public delegate void GameStartedEventHandler();

	[Signal]
	public delegate void GamePausedEventHandler(bool isPaused);

	[Signal]
	public delegate void GameOverEventHandler();

	public static GameManager Instance { get; private set; } = null!;

	public bool IsPaused { get; private set; }

	public override void _EnterTree()
	{
		Instance = this;
	}

	public void SetPaused(bool paused)
	{
		IsPaused = paused;
		GetTree().Paused = IsPaused;
		EmitSignal(SignalName.GamePaused, IsPaused);
	}
}
