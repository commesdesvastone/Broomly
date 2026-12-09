# Broomly — вікно. Логіка: core.ps1 (чищення), tools.ps1 (інструменти), analysis.ps1 (огляд ПК).

# Чіткий текст на екранах з масштабом 125–200%: кажемо Windows, що вікно саме вміє масштабуватись.
Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices;
public static class BroomlyDpi {
  [DllImport("user32.dll")] public static extern bool SetProcessDpiAwarenessContext(IntPtr v);
  [DllImport("shcore.dll")] public static extern int SetProcessDpiAwareness(int v);
}
'@
try { if (-not [BroomlyDpi]::SetProcessDpiAwarenessContext([IntPtr](-4))) { [void][BroomlyDpi]::SetProcessDpiAwareness(2) } } catch { try { [void][BroomlyDpi]::SetProcessDpiAwareness(2) } catch {} }

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Xaml, System.Drawing, Microsoft.VisualBasic

$Here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $Here 'core.ps1')
. (Join-Path $Here 'tools.ps1')
. (Join-Path $Here 'analysis.ps1')

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Broomly" Width="980" Height="840" WindowStartupLocation="CenterScreen"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent" ResizeMode="NoResize"
        FontFamily="Segoe UI Variable Text, Segoe UI" UseLayoutRounding="True" SnapsToDevicePixels="True">
  <Window.Resources>
    <SolidColorBrush x:Key="Bg" Color="#0E1016"/>
    <SolidColorBrush x:Key="Side" Color="#12141C"/>
    <SolidColorBrush x:Key="Card" Color="#171A23"/>
    <SolidColorBrush x:Key="CardHover" Color="#1D2130"/>
    <SolidColorBrush x:Key="Line" Color="#262B3A"/>
    <SolidColorBrush x:Key="Text" Color="#F2F4F8"/>
    <SolidColorBrush x:Key="Muted" Color="#8A91A6"/>
    <LinearGradientBrush x:Key="Accent" StartPoint="0,0" EndPoint="1,1">
      <GradientStop Color="#22D3EE" Offset="0"/>
      <GradientStop Color="#8B5CF6" Offset="1"/>
    </LinearGradientBrush>

    <Style TargetType="ScrollBar">
      <Setter Property="Width" Value="6"/>
      <Setter Property="MinWidth" Value="6"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ScrollBar">
            <Track x:Name="PART_Track" IsDirectionReversed="True">
              <Track.Thumb>
                <Thumb><Thumb.Template><ControlTemplate TargetType="Thumb"><Border CornerRadius="3" Background="#343A4D"/></ControlTemplate></Thumb.Template></Thumb>
              </Track.Thumb>
            </Track>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Toggle" TargetType="CheckBox">
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="CheckBox">
            <Grid Width="44" Height="24" Background="Transparent">
              <Border CornerRadius="12" Background="#2A3040"/>
              <Border x:Name="On" CornerRadius="12" Background="{StaticResource Accent}" Opacity="0"/>
              <Ellipse x:Name="Knob" Width="18" Height="18" Fill="#C9CEDB" HorizontalAlignment="Left" Margin="3,0,0,0">
                <Ellipse.RenderTransform><TranslateTransform x:Name="Shift" X="0"/></Ellipse.RenderTransform>
              </Ellipse>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsChecked" Value="True">
                <Trigger.EnterActions><BeginStoryboard><Storyboard>
                  <DoubleAnimation Storyboard.TargetName="Shift" Storyboard.TargetProperty="X" To="20" Duration="0:0:0.15"/>
                  <DoubleAnimation Storyboard.TargetName="On" Storyboard.TargetProperty="Opacity" To="1" Duration="0:0:0.15"/>
                </Storyboard></BeginStoryboard></Trigger.EnterActions>
                <Trigger.ExitActions><BeginStoryboard><Storyboard>
                  <DoubleAnimation Storyboard.TargetName="Shift" Storyboard.TargetProperty="X" To="0" Duration="0:0:0.15"/>
                  <DoubleAnimation Storyboard.TargetName="On" Storyboard.TargetProperty="Opacity" To="0" Duration="0:0:0.15"/>
                </Storyboard></BeginStoryboard></Trigger.ExitActions>
                <Setter TargetName="Knob" Property="Fill" Value="White"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.45"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Pill" TargetType="ToggleButton">
      <Setter Property="Foreground" Value="#C9CEDB"/>
      <Setter Property="FontSize" Value="13"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Margin" Value="0,0,8,8"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ToggleButton">
            <Grid>
              <Border x:Name="B" CornerRadius="10" Background="#1F2331" BorderBrush="#2A3040" BorderThickness="1"/>
              <Border x:Name="On" CornerRadius="10" Background="{StaticResource Accent}" Opacity="0"/>
              <ContentPresenter Margin="14,7" HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Background" Value="#272C3D"/></Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="On" Property="Opacity" Value="1"/>
                <Setter Property="Foreground" Value="White"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.4"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Nav" TargetType="RadioButton">
      <Setter Property="Foreground" Value="#9AA1B5"/>
      <Setter Property="FontSize" Value="14"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Margin" Value="0,0,0,4"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RadioButton">
            <Border x:Name="B" CornerRadius="12" Background="Transparent" Padding="12,10">
              <Grid>
                <Border x:Name="Bar" Width="3" CornerRadius="2" Background="{StaticResource Accent}" HorizontalAlignment="Left" Margin="-12,2,0,2" Opacity="0"/>
                <ContentPresenter VerticalAlignment="Center"/>
              </Grid>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Background" Value="#1A1D28"/></Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="B" Property="Background" Value="#1E2231"/>
                <Setter TargetName="Bar" Property="Opacity" Value="1"/>
                <Setter Property="Foreground" Value="White"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Primary" TargetType="Button">
      <Setter Property="Foreground" Value="White"/>
      <Setter Property="FontSize" Value="15"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Height" Value="46"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="B" CornerRadius="14" Background="{StaticResource Accent}" Padding="26,0">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Opacity" Value="0.88"/></Trigger>
              <Trigger Property="IsPressed" Value="True"><Setter TargetName="B" Property="Opacity" Value="0.75"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="B" Property="Opacity" Value="0.4"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Ghost" TargetType="Button">
      <Setter Property="Foreground" Value="{StaticResource Text}"/>
      <Setter Property="FontSize" Value="14"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Height" Value="46"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="B" CornerRadius="14" Background="#1B1F2B" BorderBrush="{StaticResource Line}" BorderThickness="1" Padding="18,0">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Background" Value="#242938"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="B" Property="Opacity" Value="0.4"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Small" TargetType="Button">
      <Setter Property="Foreground" Value="#C9CEDB"/>
      <Setter Property="FontSize" Value="12.5"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Margin" Value="6,0,0,0"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="B" CornerRadius="10" Background="#222737" Padding="12,6">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Background" Value="#2C3245"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="B" Property="Opacity" Value="0.35"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="TitleBtn" TargetType="Button">
      <Setter Property="Foreground" Value="{StaticResource Muted}"/>
      <Setter Property="FontFamily" Value="Segoe Fluent Icons, Segoe MDL2 Assets"/>
      <Setter Property="FontSize" Value="11"/>
      <Setter Property="Width" Value="40"/>
      <Setter Property="Height" Value="32"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="B" CornerRadius="8" Background="Transparent">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="B" Property="Background" Value="#262B3A"/>
                <Setter Property="Foreground" Value="White"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="H1" TargetType="TextBlock">
      <Setter Property="FontSize" Value="24"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Foreground" Value="{StaticResource Text}"/>
      <Setter Property="FontFamily" Value="Segoe UI Variable Display, Segoe UI"/>
    </Style>
    <Style x:Key="Sub" TargetType="TextBlock">
      <Setter Property="FontSize" Value="13"/>
      <Setter Property="Foreground" Value="{StaticResource Muted}"/>
      <Setter Property="Margin" Value="0,4,0,0"/>
      <Setter Property="TextWrapping" Value="Wrap"/>
    </Style>
    <Style x:Key="Glyph" TargetType="TextBlock">
      <Setter Property="FontFamily" Value="Segoe Fluent Icons, Segoe MDL2 Assets"/>
      <Setter Property="FontSize" Value="15"/>
      <Setter Property="VerticalAlignment" Value="Center"/>
      <Setter Property="Margin" Value="0,0,12,0"/>
    </Style>
  </Window.Resources>

  <Border Background="{StaticResource Bg}" CornerRadius="20" BorderBrush="#232838" BorderThickness="1" Margin="10">
    <Border.Effect><DropShadowEffect BlurRadius="24" ShadowDepth="0" Opacity="0.55" Color="Black"/></Border.Effect>
    <Grid>
      <Grid.ColumnDefinitions><ColumnDefinition Width="220"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>

      <!-- Бокове меню -->
      <Border x:Name="SideBar" Background="{StaticResource Side}" CornerRadius="20,0,0,20" Padding="16,20,16,20">
        <DockPanel LastChildFill="False">
          <StackPanel DockPanel.Dock="Top" Orientation="Horizontal" Margin="4,0,0,26">
            <Image x:Name="Logo" Width="38" Height="38"/>
            <TextBlock Text="Broomly" FontSize="21" FontWeight="SemiBold" Foreground="{StaticResource Text}" VerticalAlignment="Center" Margin="12,0,0,0"
                       FontFamily="Segoe UI Variable Display, Segoe UI"/>
          </StackPanel>
          <RadioButton x:Name="NavOverview" DockPanel.Dock="Top" Style="{StaticResource Nav}" GroupName="nav" Tag="PageOverview" IsChecked="True">
            <StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Glyph}" Text="&#xE9D9;"/><TextBlock Text="Огляд ПК"/></StackPanel>
          </RadioButton>
          <RadioButton x:Name="NavClean" DockPanel.Dock="Top" Style="{StaticResource Nav}" GroupName="nav" Tag="PageClean">
            <StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Glyph}" Text="&#xE74D;"/><TextBlock Text="Чищення"/></StackPanel>
          </RadioButton>
          <RadioButton x:Name="NavLarge" DockPanel.Dock="Top" Style="{StaticResource Nav}" GroupName="nav" Tag="PageLarge">
            <StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Glyph}" Text="&#xE8B7;"/><TextBlock Text="Великі файли"/></StackPanel>
          </RadioButton>
          <RadioButton x:Name="NavDups" DockPanel.Dock="Top" Style="{StaticResource Nav}" GroupName="nav" Tag="PageDups">
            <StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Glyph}" Text="&#xE8C8;"/><TextBlock Text="Дублікати"/></StackPanel>
          </RadioButton>
          <RadioButton x:Name="NavStartup" DockPanel.Dock="Top" Style="{StaticResource Nav}" GroupName="nav" Tag="PageStartup">
            <StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Glyph}" Text="&#xE7E8;"/><TextBlock Text="Автозапуск"/></StackPanel>
          </RadioButton>
          <RadioButton x:Name="NavSystem" DockPanel.Dock="Top" Style="{StaticResource Nav}" GroupName="nav" Tag="PageSystem">
            <StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Glyph}" Text="&#xE713;"/><TextBlock Text="Розклад і система"/></StackPanel>
          </RadioButton>

          <Border DockPanel.Dock="Bottom" CornerRadius="14" Background="#171A23" Padding="14,12">
            <StackPanel>
              <TextBlock x:Name="SideFreeLabel" Text="Вільно на C" FontSize="12" Foreground="{StaticResource Muted}"/>
              <TextBlock x:Name="SideFree" Text="—" FontSize="18" FontWeight="SemiBold" Foreground="{StaticResource Text}" Margin="0,2,0,8"/>
              <Grid Height="6">
                <Border CornerRadius="3" Background="#262B3A"/>
                <Border x:Name="SideBar2" CornerRadius="3" Background="{StaticResource Accent}" HorizontalAlignment="Left" Width="0"/>
              </Grid>
            </StackPanel>
          </Border>
        </DockPanel>
      </Border>

      <!-- Вміст -->
      <Grid Grid.Column="1" Margin="30,14,26,22">
        <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
        <Grid x:Name="TitleBar" Background="Transparent" Height="34" Margin="0,0,-14,0">
          <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
            <Button x:Name="MinBtn" Style="{StaticResource TitleBtn}" Content="&#xE921;"/>
            <Button x:Name="CloseBtn" Style="{StaticResource TitleBtn}" Content="&#xE8BB;"/>
          </StackPanel>
        </Grid>

        <Grid Grid.Row="1">
          <!-- ЧИЩЕННЯ -->
          <!-- ОГЛЯД ПК -->
          <ScrollViewer x:Name="PageOverview" VerticalScrollBarVisibility="Auto" Margin="0,0,-12,0" Padding="0,0,12,0">
            <StackPanel>
              <Grid>
                <StackPanel Margin="0,0,170,0">
                  <TextBlock Style="{StaticResource H1}" Text="Огляд ПК"/>
                  <TextBlock x:Name="OvSub" Style="{StaticResource Sub}" Text="Аналізую комп'ютер…"/>
                </StackPanel>
                <Button x:Name="OverviewBtn" Style="{StaticResource Ghost}" HorizontalAlignment="Right" VerticalAlignment="Top">
                  <StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Glyph}" Margin="0,0,8,0" FontSize="14" Text="&#xE72C;"/><TextBlock Text="Оновити" VerticalAlignment="Center"/></StackPanel>
                </Button>
              </Grid>
              <Grid Margin="0,18,0,0">
                <Grid.ColumnDefinitions><ColumnDefinition Width="250"/><ColumnDefinition Width="14"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
                <Border CornerRadius="18" Padding="20" Background="{StaticResource Card}">
                  <StackPanel HorizontalAlignment="Center" VerticalAlignment="Center">
                    <Grid Width="150" Height="150">
                      <Ellipse Stroke="#262B3A" StrokeThickness="12"/>
                      <Ellipse x:Name="ScoreRing" Stroke="{StaticResource Accent}" StrokeThickness="12" StrokeDashCap="Round" StrokeDashArray="0 100" RenderTransformOrigin="0.5,0.5">
                        <Ellipse.RenderTransform><RotateTransform Angle="-90"/></Ellipse.RenderTransform>
                      </Ellipse>
                      <StackPanel VerticalAlignment="Center" HorizontalAlignment="Center">
                        <TextBlock x:Name="ScoreText" Text="…" FontSize="40" FontWeight="SemiBold" Foreground="{StaticResource Text}" HorizontalAlignment="Center" FontFamily="Segoe UI Variable Display, Segoe UI"/>
                        <TextBlock Text="зі 100" FontSize="12" Foreground="{StaticResource Muted}" HorizontalAlignment="Center"/>
                      </StackPanel>
                    </Grid>
                    <TextBlock x:Name="Verdict" Text="Аналізую…" FontSize="14.5" FontWeight="SemiBold" Foreground="{StaticResource Text}" HorizontalAlignment="Center" Margin="0,14,0,0" TextAlignment="Center" TextWrapping="Wrap"/>
                  </StackPanel>
                </Border>
                <Border Grid.Column="2" CornerRadius="18" Padding="22,16" Background="{StaticResource Card}">
                  <StackPanel x:Name="Specs"/>
                </Border>
              </Grid>
              <TextBlock Text="Диски" FontSize="15" FontWeight="SemiBold" Foreground="{StaticResource Text}" Margin="4,22,0,10"/>
              <StackPanel x:Name="OvDrives"/>
              <TextBlock Text="Що можна покращити" FontSize="15" FontWeight="SemiBold" Foreground="{StaticResource Text}" Margin="4,14,0,10"/>
              <StackPanel x:Name="OvTips"/>
            </StackPanel>
          </ScrollViewer>

          <!-- ЧИЩЕННЯ -->
          <Grid x:Name="PageClean" Visibility="Collapsed">
            <Grid.RowDefinitions>
              <RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/>
            </Grid.RowDefinitions>
            <StackPanel>
              <TextBlock Style="{StaticResource H1}" Text="Чищення"/>
              <TextBlock x:Name="CleanSub" Style="{StaticResource Sub}" Text="Кеші й тимчасові файли. Показано лише те, що є на цьому комп'ютері"/>
            </StackPanel>
            <Border Grid.Row="1" Margin="0,18,0,0" CornerRadius="18" Padding="22,18" Background="{StaticResource Card}">
              <Grid>
                <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
                <StackPanel>
                  <TextBlock Text="Вільно на системному диску" FontSize="13" Foreground="{StaticResource Muted}"/>
                  <StackPanel Orientation="Horizontal" Margin="0,2,0,0">
                    <TextBlock x:Name="FreeText" Text="—" FontSize="34" FontWeight="SemiBold" Foreground="{StaticResource Text}" FontFamily="Segoe UI Variable Display, Segoe UI"/>
                    <TextBlock x:Name="TotalText" FontSize="15" Foreground="{StaticResource Muted}" VerticalAlignment="Bottom" Margin="8,0,0,8"/>
                  </StackPanel>
                  <Grid Margin="0,10,0,0" Height="8">
                    <Border CornerRadius="4" Background="#262B3A"/>
                    <Border x:Name="UsedBar" CornerRadius="4" Background="{StaticResource Accent}" HorizontalAlignment="Left" Width="0"/>
                  </Grid>
                  <TextBlock x:Name="UsedText" FontSize="12" Foreground="{StaticResource Muted}" Margin="0,8,0,0"/>
                </StackPanel>
                <StackPanel Grid.Column="1" VerticalAlignment="Center" Margin="24,0,0,0">
                  <TextBlock Text="Можна звільнити" FontSize="13" Foreground="{StaticResource Muted}" HorizontalAlignment="Right"/>
                  <TextBlock x:Name="SelText" Text="…" FontSize="28" FontWeight="SemiBold" Foreground="#5EEAD4" HorizontalAlignment="Right" FontFamily="Segoe UI Variable Display, Segoe UI"/>
                </StackPanel>
              </Grid>
            </Border>
            <Grid Grid.Row="2" Margin="4,20,4,10">
              <TextBlock Text="Що прибрати" FontSize="15" FontWeight="SemiBold" Foreground="{StaticResource Text}"/>
              <TextBlock x:Name="AllToggle" Text="Позначити все" FontSize="13" Foreground="#7DD3FC" HorizontalAlignment="Right" Cursor="Hand"/>
            </Grid>
            <ScrollViewer Grid.Row="3" VerticalScrollBarVisibility="Auto" Margin="0,0,-12,0" Padding="0,0,12,0">
              <StackPanel x:Name="List"/>
            </ScrollViewer>
            <Grid Grid.Row="4" Margin="0,16,0,0">
              <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
              <TextBlock x:Name="Status" Text="Перевіряю…" FontSize="13" Foreground="{StaticResource Muted}" VerticalAlignment="Center" TextWrapping="Wrap" Margin="4,0,12,0"/>
              <Button x:Name="ScanBtn" Grid.Column="1" Style="{StaticResource Ghost}" Margin="0,0,10,0">
                <StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Glyph}" Margin="0,0,8,0" FontSize="14" Text="&#xE72C;"/><TextBlock Text="Перевірити" VerticalAlignment="Center"/></StackPanel>
              </Button>
              <Button x:Name="CleanBtn" Grid.Column="2" Style="{StaticResource Primary}">
                <StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Glyph}" Margin="0,0,10,0" Text="&#xE74D;"/><TextBlock Text="Очистити" VerticalAlignment="Center"/></StackPanel>
              </Button>
            </Grid>
          </Grid>

          <!-- ВЕЛИКІ ФАЙЛИ -->
          <Grid x:Name="PageLarge" Visibility="Collapsed">
            <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
            <Grid>
              <StackPanel>
                <TextBlock Style="{StaticResource H1}" Text="Великі файли"/>
                <TextBlock Style="{StaticResource Sub}" x:Name="LargeSub" Text="40 найбільших файлів на системному диску (від 200 МБ). Системні папки Windows і програм не скануються."/>
              </StackPanel>
            </Grid>
            <Grid Grid.Row="1" Margin="0,16,0,12">
              <TextBlock x:Name="LargeStatus" Text="Натисни «Знайти», щоб почати" FontSize="13" Foreground="{StaticResource Muted}" VerticalAlignment="Center" TextTrimming="CharacterEllipsis" Margin="4,0,180,0"/>
              <Button x:Name="LargeBtn" Style="{StaticResource Primary}" HorizontalAlignment="Right">
                <StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Glyph}" Margin="0,0,10,0" Text="&#xE721;"/><TextBlock Text="Знайти" VerticalAlignment="Center"/></StackPanel>
              </Button>
            </Grid>
            <ScrollViewer Grid.Row="2" VerticalScrollBarVisibility="Auto" Margin="0,0,-12,0" Padding="0,0,12,0">
              <StackPanel x:Name="LargeList"/>
            </ScrollViewer>
          </Grid>

          <!-- ДУБЛІКАТИ -->
          <Grid x:Name="PageDups" Visibility="Collapsed">
            <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
            <StackPanel>
              <TextBlock Style="{StaticResource H1}" Text="Дублікати"/>
              <TextBlock Style="{StaticResource Sub}" Text="Однакові файли від 50 МБ. Перед видаленням вміст звіряється повністю, і одна копія завжди лишається. Файли програм, ігор і OneDrive захищені."/>
            </StackPanel>
            <StackPanel Grid.Row="1" Orientation="Horizontal" Margin="0,16,0,0">
              <TextBlock Text="Диски:" Foreground="{StaticResource Muted}" FontSize="13" VerticalAlignment="Center" Margin="2,0,12,8"/>
              <WrapPanel x:Name="DrivePanel"/>
            </StackPanel>
            <Grid Grid.Row="2" Margin="0,6,0,12">
              <TextBlock x:Name="DupsStatus" Text="Обери диски й натисни «Знайти»" FontSize="13" Foreground="{StaticResource Muted}" VerticalAlignment="Center" TextTrimming="CharacterEllipsis" Margin="4,0,180,0"/>
              <Button x:Name="DupsBtn" Style="{StaticResource Primary}" HorizontalAlignment="Right">
                <StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Glyph}" Margin="0,0,10,0" Text="&#xE721;"/><TextBlock Text="Знайти" VerticalAlignment="Center"/></StackPanel>
              </Button>
            </Grid>
            <ScrollViewer Grid.Row="3" VerticalScrollBarVisibility="Auto" Margin="0,0,-12,0" Padding="0,0,12,0">
              <StackPanel x:Name="DupsList"/>
            </ScrollViewer>
          </Grid>

          <!-- АВТОЗАПУСК -->
          <Grid x:Name="PageStartup" Visibility="Collapsed">
            <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
            <StackPanel>
              <TextBlock Style="{StaticResource H1}" Text="Автозапуск"/>
              <TextBlock Style="{StaticResource Sub}" Text="Програми, що стартують разом із Windows. Вимкнена програма працює як завжди, просто не запускається сама. Зміни діють з наступного входу в систему."/>
            </StackPanel>
            <TextBlock x:Name="StartupStatus" Grid.Row="1" FontSize="13" Foreground="{StaticResource Muted}" Margin="4,16,0,12"/>
            <ScrollViewer Grid.Row="2" VerticalScrollBarVisibility="Auto" Margin="0,0,-12,0" Padding="0,0,12,0">
              <StackPanel x:Name="StartupList"/>
            </ScrollViewer>
          </Grid>

          <!-- РОЗКЛАД І СИСТЕМА -->
          <ScrollViewer x:Name="PageSystem" Visibility="Collapsed" VerticalScrollBarVisibility="Auto" Margin="0,0,-12,0" Padding="0,0,12,0">
            <StackPanel>
              <TextBlock Style="{StaticResource H1}" Text="Розклад і система"/>
              <TextBlock Style="{StaticResource Sub}" Text="Автоматичне чищення і глибоке чищення Windows"/>

              <Border Margin="0,18,0,0" CornerRadius="18" Padding="22,18" Background="{StaticResource Card}">
                <StackPanel>
                  <Grid>
                    <StackPanel>
                      <TextBlock Text="Автоматичне чищення" FontSize="16" FontWeight="SemiBold" Foreground="{StaticResource Text}"/>
                      <TextBlock Text="Тихо чистить кеші за розкладом і показує сповіщення. Кошик та інсталятори не чіпає." FontSize="12.5" Foreground="{StaticResource Muted}" Margin="0,3,60,0" TextWrapping="Wrap"/>
                    </StackPanel>
                    <CheckBox x:Name="AutoToggle" Style="{StaticResource Toggle}" HorizontalAlignment="Right" VerticalAlignment="Top" Margin="0,4,0,0"/>
                  </Grid>
                  <StackPanel x:Name="AutoOptions" Margin="0,16,0,0">
                    <TextBlock Text="Як часто" FontSize="12.5" Foreground="{StaticResource Muted}" Margin="0,0,0,8"/>
                    <WrapPanel>
                      <RadioButton x:Name="FreqWeekly" GroupName="freq" Content="Щотижня" IsChecked="True">
                        <RadioButton.Style><Style TargetType="RadioButton" BasedOn="{StaticResource Pill}"/></RadioButton.Style>
                      </RadioButton>
                      <RadioButton x:Name="FreqDaily" GroupName="freq" Content="Щодня">
                        <RadioButton.Style><Style TargetType="RadioButton" BasedOn="{StaticResource Pill}"/></RadioButton.Style>
                      </RadioButton>
                    </WrapPanel>
                    <StackPanel x:Name="DayRow">
                      <TextBlock Text="День" FontSize="12.5" Foreground="{StaticResource Muted}" Margin="0,6,0,8"/>
                      <WrapPanel x:Name="DayPanel"/>
                    </StackPanel>
                    <TextBlock Text="Час" FontSize="12.5" Foreground="{StaticResource Muted}" Margin="0,6,0,8"/>
                    <WrapPanel x:Name="TimePanel"/>
                  </StackPanel>
                  <Grid Margin="0,12,0,0">
                    <TextBlock x:Name="SchedStatus" FontSize="12.5" Foreground="{StaticResource Muted}" VerticalAlignment="Center" TextWrapping="Wrap" Margin="0,0,150,0"/>
                    <Button x:Name="SchedSave" Style="{StaticResource Ghost}" HorizontalAlignment="Right" Content="Зберегти"/>
                  </Grid>
                </StackPanel>
              </Border>

              <Border Margin="0,14,0,0" CornerRadius="18" Padding="22,18" Background="{StaticResource Card}">
                <StackPanel>
                  <TextBlock Text="Глибоке чищення Windows" FontSize="16" FontWeight="SemiBold" Foreground="{StaticResource Text}"/>
                  <TextBlock Text="Потрібні права адміністратора: Windows спитає дозвіл. Відкриється вікно з ходом роботи." FontSize="12.5" Foreground="{StaticResource Muted}" Margin="0,3,0,10" TextWrapping="Wrap"/>
                  <StackPanel x:Name="AdminList"/>
                  <Grid Margin="0,12,0,0">
                    <TextBlock x:Name="AdminStatus" FontSize="12.5" Foreground="{StaticResource Muted}" VerticalAlignment="Center" TextWrapping="Wrap" Margin="0,0,280,0"/>
                    <Button x:Name="AdminBtn" Style="{StaticResource Primary}" HorizontalAlignment="Right">
                      <StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Glyph}" Margin="0,0,10,0" Text="&#xEA18;"/><TextBlock Text="Запустити як адміністратор" VerticalAlignment="Center"/></StackPanel>
                    </Button>
                  </Grid>
                </StackPanel>
              </Border>
            </StackPanel>
          </ScrollViewer>
        </Grid>
      </Grid>
    </Grid>
  </Border>
</Window>
'@

$win = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
$ui = @{}
$xaml.SelectNodes('//*[@*[local-name()="Name"]]') | ForEach-Object {
    $n = $_.Attributes | Where-Object { $_.LocalName -eq 'Name' } | Select-Object -First 1
    if ($n) { $ui[$n.Value] = $win.FindName($n.Value) }
}

$iconPath = Join-Path $Here 'icon.png'
if (Test-Path $iconPath) {
    $bi = New-Object System.Windows.Media.Imaging.BitmapImage
    $bi.BeginInit(); $bi.UriSource = New-Object System.Uri($iconPath); $bi.CacheOption = 'OnLoad'; $bi.EndInit()
    $ui.Logo.Source = $bi
    $win.Icon = $bi
}
$wa = [System.Windows.SystemParameters]::WorkArea
if ($win.Height -gt $wa.Height - 10) { $win.Height = $wa.Height - 10 }

$ui.TitleBar.Add_MouseLeftButtonDown({ $win.DragMove() })
$ui.SideBar.Add_MouseLeftButtonDown({ $win.DragMove() })
$ui.MinBtn.Add_Click({ $win.WindowState = 'Minimized' })
$ui.CloseBtn.Add_Click({ $win.Close() })

$brush = { param($hex) $c = [System.Windows.Media.ColorConverter]::ConvertFromString($hex); New-Object System.Windows.Media.SolidColorBrush $c }
$green = & $brush '#5EEAD4'; $amber = & $brush '#FBBF24'; $red = & $brush '#F87171'
$plain = & $brush '#C9CEDB'; $muted = $win.FindResource('Muted')

function New-El([string]$x) {
    $ns = 'xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"'
    return [Windows.Markup.XamlReader]::Parse(($x -replace '^\s*<(\w+)', "<`$1 $ns"))
}
function Show-InFolder([string]$p) { Start-Process explorer.exe -ArgumentList "/select,`"$p`"" }

# ─── Навігація ───────────────────────────────────────────────────────────────
$pages = 'PageOverview', 'PageClean', 'PageLarge', 'PageDups', 'PageStartup', 'PageSystem'
$script:startupLoaded = $false
$script:systemLoaded = $false
function Show-Page([string]$name) {
    foreach ($p in $pages) { $ui[$p].Visibility = if ($p -eq $name) { 'Visible' } else { 'Collapsed' } }
    if ($name -eq 'PageStartup' -and -not $script:startupLoaded) { Load-Startup }
    if ($name -eq 'PageSystem' -and -not $script:systemLoaded) { Load-System }
}
foreach ($n in 'NavOverview', 'NavClean', 'NavLarge', 'NavDups', 'NavStartup', 'NavSystem') { $ui[$n].Add_Checked({ param($s, $e) Show-Page $s.Tag }) }

# ─── Диск ────────────────────────────────────────────────────────────────────
function Update-DiskInfo {
    $d = Get-PSDrive $SysDrive.TrimEnd(':')
    $tot = $d.Used + $d.Free
    $ui.FreeText.Text = '{0:N1} ГБ' -f ($d.Free / 1GB)
    $ui.SideFree.Text = '{0:N1} ГБ' -f ($d.Free / 1GB)
    $ui.TotalText.Text = 'з {0:N0} ГБ' -f ($tot / 1GB)
    $ui.UsedText.Text = 'Зайнято {0:N1} ГБ · {1:N0}%' -f ($d.Used / 1GB), (100 * $d.Used / $tot)
    $w = $ui.UsedBar.Parent.ActualWidth; if ($w -le 0) { $w = 420 }
    $ui.UsedBar.Width = $w * $d.Used / $tot
    $w2 = $ui.SideBar2.Parent.ActualWidth; if ($w2 -le 0) { $w2 = 160 }
    $ui.SideBar2.Width = $w2 * $d.Used / $tot
}

# ─── Сторінка «Чищення» ──────────────────────────────────────────────────────
$cardXaml = @'
<Border CornerRadius="16" Padding="16,12" Margin="0,0,0,8" Background="#171A23" Cursor="Hand">
  <Grid>
    <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
    <Border Width="40" Height="40" CornerRadius="12" Background="#202534">
      <TextBlock x:Name="Glyph" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontSize="17" Foreground="#7DD3FC" HorizontalAlignment="Center" VerticalAlignment="Center"/>
    </Border>
    <StackPanel Grid.Column="1" Margin="14,0,10,0" VerticalAlignment="Center">
      <TextBlock x:Name="Title" FontSize="14.5" FontWeight="SemiBold" Foreground="#F2F4F8"/>
      <TextBlock x:Name="Desc" FontSize="12" Foreground="#8A91A6" Margin="0,2,0,0" TextTrimming="CharacterEllipsis"/>
    </StackPanel>
    <TextBlock x:Name="Size" Grid.Column="2" FontSize="14" FontWeight="SemiBold" Foreground="#C9CEDB" VerticalAlignment="Center" Margin="0,0,16,0" MinWidth="70" TextAlignment="Right"/>
    <CheckBox x:Name="Toggle" Grid.Column="3" Style="{DynamicResource Toggle}" VerticalAlignment="Center"/>
  </Grid>
</Border>
'@

function Add-Hover($el) {
    $el.Add_MouseEnter({ param($s, $e) $s.Background = $win.FindResource('CardHover') })
    $el.Add_MouseLeave({ param($s, $e) $s.Background = $win.FindResource('Card') })
}

$rows = @()
$rowMap = @{}
for ($i = 0; $i -lt $Categories.Count; $i++) {
    $c = $Categories[$i]
    if (-not (Test-CategoryPresent $c)) { continue }   # цієї програми на ПК немає
    $card = New-El $cardXaml
    $row = @{ Card = $card; Index = $i; Bytes = [long]0
              Glyph = $card.FindName('Glyph'); Title = $card.FindName('Title'); Desc = $card.FindName('Desc')
              Size = $card.FindName('Size'); Toggle = $card.FindName('Toggle') }
    $row.Glyph.Text = [string]$c.Glyph
    $row.Title.Text = $c.Name
    $row.Desc.Text = $c.Desc
    $row.Size.Text = '…'
    $row.Toggle.IsChecked = [bool]$c.Default
    $row.Toggle.Add_Click({ Update-Selected })
    $card.Tag = $row.Toggle
    $card.Add_MouseLeftButtonUp({ param($s, $e) if ($s.Tag.IsEnabled) { $s.Tag.IsChecked = -not $s.Tag.IsChecked; Update-Selected } })
    Add-Hover $card
    [void]$ui.List.Children.Add($card)
    $rows += $row
    $rowMap[$i] = $row
}

function Update-Selected {
    [long]$s = 0
    foreach ($r in $rows) { if ($r.Toggle.IsChecked) { $s += $r.Bytes } }
    $ui.SelText.Text = if ($s -gt 0) { Format-Size $s } else { '0 МБ' }
    $all = @($rows | Where-Object { -not $_.Toggle.IsChecked }).Count -eq 0
    $ui.AllToggle.Text = if ($all) { 'Зняти все' } else { 'Позначити все' }
}
$ui.AllToggle.Add_MouseLeftButtonUp({
    $target = $ui.AllToggle.Text -eq 'Позначити все'
    foreach ($r in $rows) { if ($r.Toggle.IsEnabled) { $r.Toggle.IsChecked = $target } }
    Update-Selected
})

# ─── Фонова робота ───────────────────────────────────────────────────────────
$queue = New-Object System.Collections.Concurrent.ConcurrentQueue[object]
$script:job = $null
$jobButtons = 'ScanBtn', 'CleanBtn', 'LargeBtn', 'DupsBtn', 'OverviewBtn'

function Set-Busy([bool]$b) {
    foreach ($n in $jobButtons) { $ui[$n].IsEnabled = -not $b }
    foreach ($r in $rows) { $r.Toggle.IsEnabled = -not $b }
    if ($b) { foreach ($d in $script:dupButtons) { $d.IsEnabled = $false } }
    else { foreach ($g in $script:dupGroups) { Update-Group $g } }
}

function Start-Work([string]$mode, $args2) {
    if ($script:job) { return }
    Set-Busy $true
    $ps = [powershell]::Create()
    [void]$ps.AddScript({
        param($dir, $mode, $a, $queue)
        . (Join-Path $dir 'core.ps1')
        . (Join-Path $dir 'tools.ps1')
        . (Join-Path $dir 'analysis.ps1')
        try {
            switch ($mode) {
                'scan'   { Invoke-Worker -Mode 'scan' -Indices $a -Queue $queue }
                'clean'  { Invoke-Worker -Mode 'clean' -Indices $a -Queue $queue }
                'large'  { Find-LargeFiles -Queue $queue }
                'dups'   { Find-Duplicates -Queue $queue -Drives $a }
                'deldup' { Remove-VerifiedDuplicate -Queue $queue -Target $a.Target -Others $a.Others }
                'report' { $queue.Enqueue(@{ Type = 'report'; Report = (Get-PcReport) }) }
            }
        } catch { $queue.Enqueue(@{ Type = 'error'; Text = $_.Exception.Message }) }
        $queue.Enqueue(@{ Type = 'finished'; Mode = $mode })
    }).AddArgument($Here).AddArgument($mode).AddArgument($args2).AddArgument($queue)
    $script:job = @{ PS = $ps; Handle = $ps.BeginInvoke(); Mode = $mode }
}

$script:skipped = @()
$script:dupButtons = @()
$script:dupRows = @{}
$script:dupGroups = @()

$timer = New-Object System.Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(80)
$timer.Add_Tick({
    $m = $null
    while ($queue.TryDequeue([ref]$m)) {
        $r = if ($m.ContainsKey('Index')) { $rowMap[$m.Index] } else { $null }
        switch ($m.Type) {
            'busy' { $r.Size.Text = $m.Text; $r.Size.Foreground = $muted; $ui.Status.Text = $Categories[$m.Index].Name + ' — ' + $m.Text }
            'size' { $r.Bytes = $m.Bytes; $r.Size.Text = Format-Size $m.Bytes; $r.Size.Foreground = $plain; $r.Desc.Text = $Categories[$m.Index].Desc; $r.Desc.Foreground = $muted; Update-Selected }
            'skipped' { $r.Desc.Text = $m.Text; $r.Desc.Foreground = $amber; $script:skipped += $Categories[$m.Index].App }
            'cleaned' {
                $r.Bytes = $m.Bytes; $r.Size.Text = Format-Size $m.Bytes; $r.Size.Foreground = $plain
                $t = 'Звільнено ' + (Format-Size $m.Freed)
                if ($m.Locked) { $t += " · пропущено зайнятих: $($m.Locked)" }
                $r.Desc.Text = $t; $r.Desc.Foreground = $green
                Update-Selected
            }
            'done' {
                if ($m.Mode -eq 'scan') { $ui.Status.Text = 'Готово до чищення' }
                else {
                    Add-History $m.Freed 'manual'
                    $t = 'Готово! Звільнено {0:N2} ГБ' -f ($m.Freed / 1GB)
                    if ($script:skipped.Count) { $t += ' · закрий ' + (($script:skipped | Select-Object -Unique) -join ', ') + ' і натисни ще раз' }
                    $ui.Status.Text = $t
                }
            }
            'progress' {
                $mode = if ($script:job) { $script:job.Mode } else { '' }
                if ($mode -eq 'large') { $ui.LargeStatus.Text = 'Сканую: ' + $m.Text }
                elseif ($mode -eq 'dups' -or $mode -eq 'deldup') { $ui.DupsStatus.Text = $m.Text }
            }
            'large' { Show-LargeFiles $m.Items }
            'dups' { Show-Duplicates $m.Groups }
            'dupdeleted' { Complete-DupDelete $m }
            'report' { Show-Report $m.Report }
            'error' { $ui.Status.Text = 'Помилка: ' + $m.Text; $ui.LargeStatus.Text = 'Помилка: ' + $m.Text; $ui.DupsStatus.Text = 'Помилка: ' + $m.Text }
            'finished' {
                if ($script:job) { try { [void]$script:job.PS.EndInvoke($script:job.Handle); $script:job.PS.Dispose() } catch {}; $script:job = $null }
                Set-Busy $false
                Update-DiskInfo
                if ($m.Mode -eq 'report' -and -not $script:scanned) { $script:scanned = $true; Start-Work 'scan' (Get-RowIndices) }
            }
        }
    }
})
$timer.Start()

function Get-RowIndices { return [int[]]@($rows | ForEach-Object { $_.Index }) }
$ui.ScanBtn.Add_Click({ Start-Work 'scan' (Get-RowIndices) })
$ui.CleanBtn.Add_Click({
    $sel = [int[]]@($rows | Where-Object { $_.Toggle.IsChecked } | ForEach-Object { $_.Index })
    if ($sel.Count -eq 0) { $ui.Status.Text = 'Нічого не позначено'; return }
    if ($sel | Where-Object { $Categories[$_].Kind -eq 'recycle' }) {
        $a = [System.Windows.MessageBox]::Show($win, 'Кошик буде спорожнено назавжди, файли з нього не повернути. Продовжити?', 'Broomly', 'YesNo', 'Warning')
        if ($a -ne 'Yes') { $ui.Status.Text = 'Скасовано'; return }
    }
    $script:skipped = @()
    Start-Work 'clean' $sel
})

# ─── Великі файли ────────────────────────────────────────────────────────────
$fileRowXaml = @'
<Border CornerRadius="14" Padding="14,10" Margin="0,0,0,8" Background="#171A23">
  <Grid>
    <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
    <Border Width="36" Height="36" CornerRadius="10" Background="#202534">
      <TextBlock x:Name="Glyph" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontSize="15" Foreground="#7DD3FC" HorizontalAlignment="Center" VerticalAlignment="Center"/>
    </Border>
    <StackPanel Grid.Column="1" Margin="12,0,10,0" VerticalAlignment="Center">
      <TextBlock x:Name="Title" FontSize="13.5" FontWeight="SemiBold" Foreground="#F2F4F8" TextTrimming="CharacterEllipsis"/>
      <TextBlock x:Name="Desc" FontSize="11.5" Foreground="#8A91A6" Margin="0,2,0,0" TextTrimming="CharacterEllipsis"/>
    </StackPanel>
    <TextBlock x:Name="Size" Grid.Column="2" FontSize="13.5" FontWeight="SemiBold" Foreground="#C9CEDB" VerticalAlignment="Center" Margin="0,0,10,0" MinWidth="64" TextAlignment="Right"/>
    <StackPanel Grid.Column="3" Orientation="Horizontal" VerticalAlignment="Center">
      <Button x:Name="Open" Style="{DynamicResource Small}" Content="Показати"/>
      <Button x:Name="Del" Style="{DynamicResource Small}" Content="У кошик"/>
    </StackPanel>
  </Grid>
</Border>
'@

function Get-FileGlyph([string]$name) {
    switch -regex ([IO.Path]::GetExtension($name).ToLower()) {
        '^\.(mp4|mov|mkv|avi|webm|m4v)$' { return [char]0xE714 }
        '^\.(zip|rar|7z|tar|gz)$' { return [char]0xF012 }
        '^\.(exe|msi)$' { return [char]0xE896 }
        '^\.(iso|img|vhdx?)$' { return [char]0xE958 }
        '^\.(jpg|jpeg|png|heic|psd)$' { return [char]0xE91B }
        '^\.(mp3|wav|flac|m4a)$' { return [char]0xE8D6 }
        default { return [char]0xE8A5 }
    }
}

function Show-LargeFiles($items) {
    $ui.LargeList.Children.Clear()
    [long]$sum = 0
    foreach ($it in $items) {
        $sum += $it.Bytes
        $card = New-El $fileRowXaml
        $card.FindName('Glyph').Text = [string](Get-FileGlyph $it.Name)
        $card.FindName('Title').Text = $it.Name
        $desc = $card.FindName('Desc')
        $desc.Text = $it.Folder + '  ·  ' + $it.Date
        $card.FindName('Size').Text = Format-Size $it.Bytes
        $it.Card = $card
        $open = $card.FindName('Open'); $open.Tag = $it
        $open.Add_Click({ param($s, $e) Show-InFolder $s.Tag.Path })
        $del = $card.FindName('Del'); $del.Tag = $it
        if ($it.Protected) {
            $del.IsEnabled = $false; $del.ToolTip = 'Захищено: ' + $it.Reason
            $desc.Text = 'Захищено (' + $it.Reason + ') · ' + $desc.Text; $desc.Foreground = $green
        } elseif ($it.AppData) {
            $desc.Text = 'Дані програми — видаляй, лише якщо знаєш, що це · ' + $desc.Text; $desc.Foreground = $amber
        }
        $del.Add_Click({
            param($s, $e)
            $f = $s.Tag
            $a = [System.Windows.MessageBox]::Show($win, "Перемістити в кошик?`n`n$($f.Path)`n`nЩоб звільнити місце, потім спорожни кошик.", 'Broomly', 'YesNo', 'Question')
            if ($a -ne 'Yes') { return }
            try {
                [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($f.Path, 'OnlyErrorDialogs', 'SendToRecycleBin')
                $ui.LargeList.Children.Remove($f.Card)
                $ui.LargeStatus.Text = 'У кошику: ' + $f.Name
                Update-DiskInfo
            } catch { $ui.LargeStatus.Text = 'Не вдалося: ' + $_.Exception.Message }
        })
        [void]$ui.LargeList.Children.Add($card)
    }
    $ui.LargeStatus.Text = if ($items.Count) { 'Знайдено {0} файлів, разом {1}' -f $items.Count, (Format-Size $sum) } else { 'Великих файлів не знайдено' }
}
$ui.LargeBtn.Add_Click({ $ui.LargeList.Children.Clear(); $ui.LargeStatus.Text = 'Сканую…'; Start-Work 'large' $null })

# ─── Дублікати ───────────────────────────────────────────────────────────────
$groupXaml = @'
<Border CornerRadius="16" Padding="16,14" Margin="0,0,0,10" Background="#171A23">
  <StackPanel>
    <Grid Margin="0,0,0,8">
      <TextBlock x:Name="Title" FontSize="14" FontWeight="SemiBold" Foreground="#F2F4F8" TextTrimming="CharacterEllipsis" Margin="0,0,180,0"/>
      <TextBlock x:Name="Save" FontSize="13" FontWeight="SemiBold" Foreground="#5EEAD4" HorizontalAlignment="Right"/>
    </Grid>
    <StackPanel x:Name="Files"/>
  </StackPanel>
</Border>
'@
$dupFileXaml = @'
<Border CornerRadius="10" Padding="12,8" Margin="0,4,0,0" Background="#1D2130">
  <Grid>
    <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
    <StackPanel VerticalAlignment="Center" Margin="0,0,10,0">
      <TextBlock x:Name="Path" FontSize="12.5" Foreground="#D5D9E3" TextTrimming="CharacterEllipsis"/>
      <TextBlock x:Name="Note" FontSize="11.5" Foreground="#8A91A6" Margin="0,2,0,0"/>
    </StackPanel>
    <StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Center">
      <Button x:Name="Open" Style="{DynamicResource Small}" Content="Показати"/>
      <Button x:Name="Del" Style="{DynamicResource Small}" Content="Видалити"/>
    </StackPanel>
  </Grid>
</Border>
'@

function Update-Group($g) {
    $left = @($g.Files | Where-Object { -not $_.Deleted }).Count
    $g.TitleEl.Text = '{0} · {1} копії по {2}' -f [IO.Path]::GetFileName($g.Files[0].Path), $left, (Format-Size $g.Bytes)
    $g.SaveEl.Text = if ($left -gt 1) { 'Можна звільнити ' + (Format-Size ($g.Bytes * ($left - 1))) } else { 'Лишилась одна копія' }
    foreach ($f in $g.Files) {
        if ($f.DelBtn) { $f.DelBtn.IsEnabled = (-not $f.Deleted) -and (-not $f.Protected) -and ($left -gt 1) -and (-not $script:job) }
    }
}

function Show-Duplicates($groups) {
    $ui.DupsList.Children.Clear()
    $script:dupButtons = @()
    $script:dupRows = @{}
    $script:dupGroups = @($groups)
    [long]$save = 0
    foreach ($g in $groups) {
        $save += $g.Bytes * ($g.Files.Count - 1)
        $card = New-El $groupXaml
        $g.TitleEl = $card.FindName('Title'); $g.SaveEl = $card.FindName('Save')
        $panel = $card.FindName('Files')
        foreach ($f in $g.Files) {
            $f.Group = $g
            $row = New-El $dupFileXaml
            $row.FindName('Path').Text = $f.Path
            $note = $row.FindName('Note')
            $note.Text = 'Змінено ' + $f.Date
            if ($f.Protected) { $note.Text = 'Захищено (' + $f.Reason + ') · ' + $note.Text; $note.Foreground = $green }
            $f.Row = $row; $f.NoteEl = $note
            $open = $row.FindName('Open'); $open.Tag = $f
            $open.Add_Click({ param($s, $e) Show-InFolder $s.Tag.Path })
            $del = $row.FindName('Del'); $del.Tag = $f; $f.DelBtn = $del
            if ($f.Protected) { $del.IsEnabled = $false; $del.ToolTip = 'Захищено: ' + $f.Reason }
            $del.Add_Click({
                param($s, $e)
                $f = $s.Tag
                $others = @($f.Group.Files | Where-Object { -not $_.Deleted -and $_.Path -ne $f.Path } | ForEach-Object { $_.Path })
                $a = [System.Windows.MessageBox]::Show($win, "Видалити назавжди цю копію?`n`n$($f.Path)`n`nПеред видаленням вміст буде повністю звірено з копією:`n$($others[0])", 'Broomly', 'YesNo', 'Warning')
                if ($a -ne 'Yes') { return }
                Start-Work 'deldup' @{ Target = $f.Path; Others = $others }
            })
            $script:dupButtons += $del
            $script:dupRows[$f.Path] = $f
            [void]$panel.Children.Add($row)
        }
        Update-Group $g
        [void]$ui.DupsList.Children.Add($card)
    }
    $ui.DupsStatus.Text = if ($groups.Count) { 'Знайдено груп: {0} · можна звільнити до {1}' -f $groups.Count, (Format-Size $save) } else { 'Дублікатів не знайдено' }
}

function Complete-DupDelete($m) {
    $ui.DupsStatus.Text = $m.Text
    $f = $script:dupRows[$m.Path]
    if (-not $f) { return }
    if ($m.Ok) {
        $f.Deleted = $true
        $f.NoteEl.Text = 'Видалено'; $f.NoteEl.Foreground = $green
        $f.DelBtn.IsEnabled = $false
        $f.Row.Opacity = 0.5
    } else { $f.NoteEl.Text = $m.Text; $f.NoteEl.Foreground = $red }
    $script:dupFinishGroup = $f.Group
}
$ui.DupsBtn.Add_Click({
    $drv = @($ui.DrivePanel.Children | Where-Object { $_.IsChecked } | ForEach-Object { $_.Tag })
    if (-not $drv) { $ui.DupsStatus.Text = 'Обери хоча б один диск'; return }
    $ui.DupsList.Children.Clear(); $ui.DupsStatus.Text = 'Шукаю…'
    Start-Work 'dups' ([string[]]$drv)
})

# ─── Автозапуск ──────────────────────────────────────────────────────────────
$startupXaml = @'
<Border CornerRadius="16" Padding="16,12" Margin="0,0,0,8" Background="#171A23">
  <Grid>
    <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
    <Border Width="40" Height="40" CornerRadius="12" Background="#202534">
      <Grid>
        <TextBlock x:Name="Glyph" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontSize="16" Foreground="#7DD3FC" HorizontalAlignment="Center" VerticalAlignment="Center" Text="&#xE7E8;"/>
        <Image x:Name="Icon" Width="24" Height="24"/>
      </Grid>
    </Border>
    <StackPanel Grid.Column="1" Margin="14,0,10,0" VerticalAlignment="Center">
      <TextBlock x:Name="Title" FontSize="14.5" FontWeight="SemiBold" Foreground="#F2F4F8" TextTrimming="CharacterEllipsis"/>
      <TextBlock x:Name="Desc" FontSize="12" Foreground="#8A91A6" Margin="0,2,0,0" TextTrimming="CharacterEllipsis"/>
    </StackPanel>
    <CheckBox x:Name="Toggle" Grid.Column="2" Style="{DynamicResource Toggle}" VerticalAlignment="Center"/>
  </Grid>
</Border>
'@

function Get-ExeIcon([string]$exe) {
    try {
        if (-not $exe -or -not (Test-Path -LiteralPath $exe)) { return $null }
        $ico = [System.Drawing.Icon]::ExtractAssociatedIcon($exe)
        $src = [System.Windows.Interop.Imaging]::CreateBitmapSourceFromHIcon($ico.Handle, [System.Windows.Int32Rect]::Empty, [System.Windows.Media.Imaging.BitmapSizeOptions]::FromEmptyOptions())
        $ico.Dispose()
        return $src
    } catch { return $null }
}

function Load-Startup {
    $script:startupLoaded = $true
    $ui.StartupList.Children.Clear()
    $items = @(Get-StartupItems | Sort-Object { -not $_.Editable }, { $_.Display })
    foreach ($it in $items) {
        $card = New-El $startupXaml
        $card.FindName('Title').Text = $it.Display
        $desc = $card.FindName('Desc')
        $desc.Text = if ($it.Publisher) { $it.Publisher } else { $it.Command }
        $icon = Get-ExeIcon $it.Exe
        if ($icon) { $card.FindName('Icon').Source = $icon; $card.FindName('Glyph').Visibility = 'Collapsed' }
        $t = $card.FindName('Toggle')
        $t.IsChecked = [bool]$it.Enabled
        $t.Tag = @{ Item = $it; Desc = $desc }
        if ($it.System) { $t.IsEnabled = $false; $desc.Text = 'Системне — краще лишити · ' + $desc.Text }
        elseif (-not $it.Editable) { $t.IsEnabled = $false; $desc.Text = 'Для всіх користувачів, змінюється з правами адміністратора · ' + $desc.Text }
        $t.Add_Click({
            param($s, $e)
            try {
                Set-StartupItem $s.Tag.Item ([bool]$s.IsChecked)
                $ui.StartupStatus.Text = '{0}: {1}' -f $s.Tag.Item.Display, $(if ($s.IsChecked) { 'запускатиметься з Windows' } else { 'більше не запускатиметься з Windows' })
            } catch {
                $s.IsChecked = -not $s.IsChecked
                $ui.StartupStatus.Text = 'Не вдалося змінити: ' + $_.Exception.Message
            }
        })
        [void]$ui.StartupList.Children.Add($card)
    }
    $on = @($items | Where-Object { $_.Enabled }).Count
    $ui.StartupStatus.Text = 'Програм в автозапуску: {0}, з них увімкнено: {1}' -f $items.Count, $on
}

# ─── Розклад і система ───────────────────────────────────────────────────────
$dayNames = @(@('Пн', 1), @('Вт', 2), @('Ср', 3), @('Чт', 4), @('Пт', 5), @('Сб', 6), @('Нд', 0))
$times = '09:00', '12:00', '15:00', '18:00', '21:00'
$pillStyle = New-Object System.Windows.Style ([System.Windows.Controls.RadioButton]), $win.FindResource('Pill')
$dayBtns = @(); $timeBtns = @()
foreach ($d in $dayNames) {
    $b = New-Object System.Windows.Controls.RadioButton
    $b.GroupName = 'day'; $b.Content = $d[0]; $b.Tag = $d[1]; $b.Style = $pillStyle; $b.MinWidth = 52
    [void]$ui.DayPanel.Children.Add($b); $dayBtns += $b
}
foreach ($t in $times) {
    $b = New-Object System.Windows.Controls.RadioButton
    $b.GroupName = 'time'; $b.Content = $t; $b.Tag = $t; $b.Style = $pillStyle
    [void]$ui.TimePanel.Children.Add($b); $timeBtns += $b
}
function Update-AutoUi {
    $ui.AutoOptions.IsEnabled = [bool]$ui.AutoToggle.IsChecked
    $ui.AutoOptions.Opacity = if ($ui.AutoToggle.IsChecked) { 1 } else { 0.45 }
    $ui.DayRow.Visibility = if ($ui.FreqWeekly.IsChecked) { 'Visible' } else { 'Collapsed' }
}
$ui.AutoToggle.Add_Click({ Update-AutoUi })
$ui.FreqWeekly.Add_Checked({ Update-AutoUi })
$ui.FreqDaily.Add_Checked({ Update-AutoUi })

$adminOpts = @(
    @{ Key = 'WinSxS';      Name = 'Старі компоненти Windows (WinSxS)'; Desc = 'Зазвичай 2–5 ГБ. Триває 5–20 хвилин'; On = $true }
    @{ Key = 'UpdateCache'; Name = 'Кеш оновлень Windows'; Desc = 'Вже встановлені завантаження оновлень'; On = $true }
    @{ Key = 'DeliveryOpt'; Name = 'Кеш оптимізації доставки'; Desc = 'Файли оновлень для інших комп''ютерів у мережі'; On = $true }
    @{ Key = 'WinTemp';     Name = 'Системна папка Temp'; Desc = 'C:\Windows\Temp, файли старші за добу'; On = $true }
    @{ Key = 'Hiber';       Name = 'Зменшити файл сплячого режиму'; Desc = 'Звільняє ~3 ГБ, швидкий запуск Windows лишається'; On = $false }
)
$optXaml = @'
<Grid Margin="0,6,0,6">
  <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
  <StackPanel>
    <TextBlock x:Name="Title" FontSize="14" FontWeight="SemiBold" Foreground="#F2F4F8"/>
    <TextBlock x:Name="Desc" FontSize="12" Foreground="#8A91A6" Margin="0,2,0,0"/>
  </StackPanel>
  <CheckBox x:Name="Toggle" Grid.Column="1" Style="{DynamicResource Toggle}" VerticalAlignment="Center"/>
</Grid>
'@
foreach ($o in $adminOpts) {
    $el = New-El $optXaml
    $el.FindName('Title').Text = $o.Name
    $el.FindName('Desc').Text = $o.Desc
    $o.Toggle = $el.FindName('Toggle'); $o.Toggle.IsChecked = $o.On
    [void]$ui.AdminList.Children.Add($el)
}

function Update-LastRun {
    $last = Get-LastAutoRun
    $sched = Get-AutoSchedule
    $t = if ($sched.On) {
        if ($sched.Weekly) { 'Увімкнено: щотижня, {0}, о {1}' -f (($dayNames | Where-Object { $_[1] -eq $sched.Day })[0]), $sched.Time }
        else { 'Увімкнено: щодня о {0}' -f $sched.Time }
    } else { 'Вимкнено' }
    if ($last) {
        $src = switch ($last.Source) { 'auto' { 'автоматичне' } 'admin' { 'глибоке' } default { 'ручне' } }
        $t += ' · Останнє чищення ({0}): {1}, звільнено {2}' -f $src, $last.When, (Format-Size $last.Freed)
    }
    $ui.SchedStatus.Text = $t
}

function Load-System {
    $script:systemLoaded = $true
    $s = Get-AutoSchedule
    $ui.AutoToggle.IsChecked = [bool]$s.On
    if ($s.On) {
        $ui.FreqWeekly.IsChecked = [bool]$s.Weekly; $ui.FreqDaily.IsChecked = -not $s.Weekly
        foreach ($b in $dayBtns) { if ($b.Tag -eq $s.Day) { $b.IsChecked = $true } }
        foreach ($b in $timeBtns) { if ($b.Tag -eq $s.Time) { $b.IsChecked = $true } }
    }
    if (-not ($dayBtns | Where-Object { $_.IsChecked })) { $dayBtns[6].IsChecked = $true }
    if (-not ($timeBtns | Where-Object { $_.IsChecked })) { $timeBtns[1].IsChecked = $true }
    Update-AutoUi
    Update-LastRun
}

$ui.SchedSave.Add_Click({
    try {
        $day = ($dayBtns | Where-Object { $_.IsChecked } | Select-Object -First 1).Tag
        $time = ($timeBtns | Where-Object { $_.IsChecked } | Select-Object -First 1).Tag
        Set-AutoSchedule ([bool]$ui.AutoToggle.IsChecked) ([bool]$ui.FreqWeekly.IsChecked) ([int]$day) ([string]$time)
        Update-LastRun
        $ui.SchedStatus.Text = 'Збережено. ' + $ui.SchedStatus.Text
    } catch { $ui.SchedStatus.Text = 'Не вдалося зберегти: ' + $_.Exception.Message }
})

$ui.AdminBtn.Add_Click({
    $flags = @($adminOpts | Where-Object { $_.Toggle.IsChecked } | ForEach-Object { '-' + $_.Key })
    if (-not $flags) { $ui.AdminStatus.Text = 'Нічого не позначено'; return }
    $argLine = '-NoProfile -ExecutionPolicy Bypass -File "{0}" {1}' -f (Join-Path $Here 'admin-clean.ps1'), ($flags -join ' ')
    try {
        Start-Process powershell.exe -Verb RunAs -ArgumentList $argLine -ErrorAction Stop
        $ui.AdminStatus.Text = 'Запущено в окремому вікні. Коли закінчиться, натисни там Enter.'
    } catch { $ui.AdminStatus.Text = 'Скасовано: без дозволу адміністратора це не запуститься' }
})

# ─── Огляд ПК ────────────────────────────────────────────────────────────────
$specXaml = @"
<Grid Margin="0,5,0,5">
  <Grid.ColumnDefinitions><ColumnDefinition Width="158"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
  <TextBlock x:Name="K" FontSize="12.5" Foreground="#8A91A6" VerticalAlignment="Top" Margin="0,1,0,0"/>
  <StackPanel Grid.Column="1">
    <TextBlock x:Name="V" FontSize="13.5" FontWeight="SemiBold" Foreground="#F2F4F8" TextWrapping="Wrap"/>
    <TextBlock x:Name="D" FontSize="11.5" Foreground="#8A91A6" TextWrapping="Wrap"/>
  </StackPanel>
</Grid>
"@
$driveXaml = @"
<Border CornerRadius="16" Padding="16,12" Margin="0,0,0,8" Background="#171A23">
  <Grid>
    <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
    <Border Width="40" Height="40" CornerRadius="12" Background="#202534">
      <TextBlock FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontSize="17" Foreground="#7DD3FC" HorizontalAlignment="Center" VerticalAlignment="Center" Text="&#xEDA2;"/>
    </Border>
    <StackPanel Grid.Column="1" Margin="14,0,0,0">
      <Grid>
        <TextBlock x:Name="Title" FontSize="14" FontWeight="SemiBold" Foreground="#F2F4F8"/>
        <TextBlock x:Name="Free" FontSize="13" Foreground="#C9CEDB" HorizontalAlignment="Right"/>
      </Grid>
      <Grid Height="6" Margin="0,8,0,6">
        <Border CornerRadius="3" Background="#262B3A"/>
        <Border x:Name="Bar" CornerRadius="3" HorizontalAlignment="Left" Width="0"/>
      </Grid>
      <TextBlock x:Name="Desc" FontSize="11.5" Foreground="#8A91A6"/>
    </StackPanel>
  </Grid>
</Border>
"@
$tipXaml = @"
<Border CornerRadius="16" Padding="16,12" Margin="0,0,0,8" Background="#171A23">
  <Grid>
    <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
    <Ellipse x:Name="Dot" Width="10" Height="10" VerticalAlignment="Top" Margin="2,5,14,0"/>
    <StackPanel Grid.Column="1" Margin="0,0,10,0">
      <TextBlock x:Name="Title" FontSize="14" FontWeight="SemiBold" Foreground="#F2F4F8" TextWrapping="Wrap"/>
      <TextBlock x:Name="Text" FontSize="12.5" Foreground="#8A91A6" Margin="0,3,0,0" TextWrapping="Wrap"/>
    </StackPanel>
    <Button x:Name="Go" Grid.Column="2" Style="{DynamicResource Small}" VerticalAlignment="Center" Visibility="Collapsed"/>
  </Grid>
</Border>
"@
$navByPage = @{ PageOverview = 'NavOverview'; PageClean = 'NavClean'; PageLarge = 'NavLarge'; PageDups = 'NavDups'; PageStartup = 'NavStartup'; PageSystem = 'NavSystem' }

function Add-Spec([string]$k, [string]$v, [string]$d) {
    $el = New-El $specXaml
    $el.FindName('K').Text = $k; $el.FindName('V').Text = $v
    $dd = $el.FindName('D'); if ($d) { $dd.Text = $d } else { $dd.Visibility = 'Collapsed' }
    [void]$ui.Specs.Children.Add($el)
}

function Show-Report($rep) {
    $ui.OvSub.Text = 'Оновлено о ' + (Get-Date -Format 'HH:mm')
    $ui.ScoreText.Text = [string]$rep.Score
    $ui.Verdict.Text = $rep.Verdict
    $units = [math]::PI * (150 - 12) / 12
    $dc = [System.Windows.Media.DoubleCollection]::new(); $dc.Add([double]($units * $rep.Score / 100)); $dc.Add([double]200); $ui.ScoreRing.StrokeDashArray = $dc
    $ui.ScoreRing.Stroke = if ($rep.Score -ge 85) { $win.FindResource('Accent') } elseif ($rep.Score -ge 60) { $amber } else { $red }

    $ui.Specs.Children.Clear()
    Add-Spec 'Процесор' $rep.Cpu $rep.CpuCores
    Add-Spec 'Пам''ять' $rep.Ram $rep.RamDetail
    Add-Spec 'Відеокарта' $rep.Gpu ''
    Add-Spec 'Система' $rep.Windows $rep.Device
    Add-Spec 'Без перезавантаження' $rep.Uptime ''
    Add-Spec 'Антивірус' $rep.Antivirus ''

    $ui.OvDrives.Children.Clear()
    foreach ($d in $rep.Drives) {
        $el = New-El $driveXaml
        $label = if ($d.Label) { " · $($d.Label)" } else { '' }
        $el.FindName('Title').Text = "$($d.Letter)$label" + $(if ($d.System) { ' · системний' } else { '' })
        $el.FindName('Free').Text = 'вільно {0} з {1}' -f (Format-Size $d.Free), (Format-Size $d.Total)
        $pct = if ($d.Total) { ($d.Total - $d.Free) / $d.Total } else { 0 }
        $bar = $el.FindName('Bar'); $bar.Tag = $pct
        $bar.Background = if ($pct -gt 0.9) { $red } elseif ($pct -gt 0.8) { $amber } else { $win.FindResource('Accent') }
        $bar.Parent.Add_SizeChanged({ param($s, $e) $b = $s.Children[1]; $b.Width = $s.ActualWidth * $b.Tag })
        $health = switch ($d.Health) { 'Healthy' { 'справний' } '' { '' } default { "стан: $($d.Health)" } }
        $el.FindName('Desc').Text = (@($d.Type, $d.Model, $health) | Where-Object { $_ }) -join ' · '
        [void]$ui.OvDrives.Children.Add($el)
    }

    $ui.OvTips.Children.Clear()
    foreach ($tp in $rep.Tips) {
        $el = New-El $tipXaml
        $el.FindName('Title').Text = $tp.Title
        $el.FindName('Text').Text = $tp.Text
        $el.FindName('Dot').Fill = switch ($tp.Level) { 'bad' { $red } 'warn' { $amber } 'ok' { $green } default { & $brush '#7DD3FC' } }
        if ($tp.Page) {
            $go = $el.FindName('Go'); $go.Content = $tp.Button; $go.Tag = $tp.Page; $go.Visibility = 'Visible'
            $go.Add_Click({ param($s, $e) $ui[$navByPage[$s.Tag]].IsChecked = $true })
        }
        [void]$ui.OvTips.Children.Add($el)
    }
}
$ui.OverviewBtn.Add_Click({ $ui.OvSub.Text = 'Аналізую комп''ютер…'; Start-Work 'report' $null })

# ─── Диски для пошуку дублікатів ─────────────────────────────────────────────
foreach ($d in @(Get-FixedDrives)) {
    $b = New-Object System.Windows.Controls.Primitives.ToggleButton
    $b.Style = $win.FindResource('Pill'); $b.Tag = $d.Letter
    $b.Content = if ($d.Type -eq 'HDD') { "$($d.Letter) (HDD, повільно)" } else { $d.Letter }
    $b.IsChecked = ($d.Type -ne 'HDD')
    [void]$ui.DrivePanel.Children.Add($b)
}

$ui.SideFreeLabel.Text = "Вільно на $SysDrive"
$script:scanned = $false
$win.Add_ContentRendered({ Update-DiskInfo; Start-Work 'report' $null })
$win.Add_Closed({ $timer.Stop(); if ($script:job) { try { $script:job.PS.Stop() } catch {} } })
[void]$win.ShowDialog()
