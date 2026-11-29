# THE VOID // Tiling dashboard — control tiling and edit theme, layout, workspaces, bar and hotkeys.
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms
. (Join-Path $PSScriptRoot 'void-common.ps1')

# One dashboard only
$mutex = New-Object System.Threading.Mutex($false, 'Local\VOID-Tiling-Dashboard')
if (-not $mutex.WaitOne(0)) { exit }

Add-Type @'
public class VoidWorkspace {
    public string Name { get; set; }
    public string Layout { get; set; }
    public int Columns { get; set; }
    public bool Center { get; set; }
}
'@

$KomorebiPath = Join-Path $VoidHome 'komorebi.json'
$BarPaths = @('komorebi.bar.json', 'komorebi.bar.top.json') | ForEach-Object { Join-Path $VoidHome $_ } | Where-Object { Test-Path $_ }
$WhkdPath = Join-Path $VoidHome 'whkdrc'

$BaseKeys = 0..15 | ForEach-Object { 'base_{0:x2}' -f $_ }
$BaseValues = 0..15 | ForEach-Object { 'Base{0:X2}' -f $_ }
$Layouts = 'Scrolling', 'BSP', 'Columns', 'Rows', 'VerticalStack', 'HorizontalStack', 'UltrawideVerticalStack', 'RightMainVerticalStack', 'Grid'
$AnimStyles = 'Linear', 'EaseInSine', 'EaseOutSine', 'EaseInOutSine', 'EaseInQuad', 'EaseOutQuad', 'EaseInOutQuad', 'EaseInCubic', 'EaseOutCubic', 'EaseInOutCubic', 'EaseInQuart', 'EaseOutQuart', 'EaseInOutQuart', 'EaseInQuint', 'EaseOutQuint', 'EaseInOutQuint', 'EaseInExpo', 'EaseOutExpo', 'EaseInOutExpo', 'EaseInCirc', 'EaseOutCirc', 'EaseInOutCirc', 'EaseInBack', 'EaseOutBack', 'EaseInOutBack', 'EaseInElastic', 'EaseOutElastic', 'EaseInOutElastic', 'EaseInBounce', 'EaseOutBounce', 'EaseInOutBounce'
$Widgets = 'Media', 'Network', 'Memory', 'Cpu', 'Storage', 'Keyboard', 'Systray', 'Update', 'Date', 'Time', 'Battery'
$PaletteNames = 'Void Black', 'Jet Black', 'Charcoal', 'Smoke Gray', 'Ash Gray', 'Metallic Silver', 'Light Ash', 'Bone White', 'Glitch Red', 'Crimson Red', 'Neon Crimson', 'Blood Red', 'Steel Gray', 'Stream Red', 'Dried Blood', 'Rust'
$Roles = [ordered]@{
    single_border           = 'Focused window'
    stack_border            = 'Stacked column'
    monocle_border          = 'Monocle (fullscreen)'
    floating_border         = 'Floating window'
    unfocused_border        = 'Unfocused window'
    unfocused_locked_border = 'Unfocused + locked'
    stackbar_background     = 'Stackbar background'
    stackbar_focused_text   = 'Stackbar focused text'
    stackbar_unfocused_text = 'Stackbar unfocused text'
    bar_accent              = 'Bar accent'
}

function Read-Json($path) { Get-Content $path -Raw -Encoding UTF8 | ConvertFrom-Json }
function Write-Json($obj, $path) {
    [IO.File]::WriteAllText($path, ($obj | ConvertTo-Json -Depth 32), (New-Object Text.UTF8Encoding $false))
}
function Set-Prop($obj, $name, $value) {
    if ($obj.PSObject.Properties[$name]) { $obj.$name = $value } else { $obj | Add-Member -NotePropertyName $name -NotePropertyValue $value }
}
function Get-Prop($obj, $name, $default) {
    if ($obj -and $obj.PSObject.Properties[$name] -and $null -ne $obj.$name) { $obj.$name } else { $default }
}

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="THE VOID // Tiling Dashboard" Width="1100" Height="760" MinWidth="900" MinHeight="600"
        Background="#050505" Foreground="#C8C8C8" WindowStartupLocation="CenterScreen"
        FontFamily="Segoe UI Variable Text, Segoe UI" FontSize="13">
  <Window.Resources>
    <SolidColorBrush x:Key="Crimson" Color="#FF1A1A"/>
    <SolidColorBrush x:Key="Line" Color="#2A2A2A"/>

    <Style TargetType="TextBlock">
      <Setter Property="Foreground" Value="#C8C8C8"/>
      <Setter Property="VerticalAlignment" Value="Center"/>
    </Style>

    <Style TargetType="Button">
      <Setter Property="Foreground" Value="#C8C8C8"/>
      <Setter Property="Background" Value="#151515"/>
      <Setter Property="BorderBrush" Value="#2A2A2A"/>
      <Setter Property="Padding" Value="16,8"/>
      <Setter Property="Margin" Value="0,0,8,8"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="Bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="1" CornerRadius="3" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="Bd" Property="BorderBrush" Value="#FF1A1A"/>
              </Trigger>
              <Trigger Property="IsPressed" Value="True">
                <Setter TargetName="Bd" Property="Background" Value="#8B0000"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter TargetName="Bd" Property="Opacity" Value="0.4"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="Primary" TargetType="Button" BasedOn="{StaticResource {x:Type Button}}">
      <Setter Property="Background" Value="#B00012"/>
      <Setter Property="BorderBrush" Value="#FF1A1A"/>
      <Setter Property="Foreground" Value="#F2EEEE"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
    </Style>

    <Style TargetType="TextBox">
      <Setter Property="Foreground" Value="#F2EEEE"/>
      <Setter Property="Background" Value="#0A0A0A"/>
      <Setter Property="BorderBrush" Value="#2A2A2A"/>
      <Setter Property="CaretBrush" Value="#FF1A1A"/>
      <Setter Property="SelectionBrush" Value="#8B0000"/>
      <Setter Property="Padding" Value="6,5"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="TextBox">
            <Border x:Name="Bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="1" CornerRadius="3">
              <ScrollViewer x:Name="PART_ContentHost" Margin="{TemplateBinding Padding}"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsKeyboardFocused" Value="True">
                <Setter TargetName="Bd" Property="BorderBrush" Value="#FF1A1A"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style TargetType="CheckBox">
      <Setter Property="Foreground" Value="#C8C8C8"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="CheckBox">
            <StackPanel Orientation="Horizontal" Background="Transparent">
              <Border x:Name="Box" Width="18" Height="18" CornerRadius="3" BorderThickness="1"
                      BorderBrush="#3A3A3A" Background="#0A0A0A">
                <Path x:Name="Mark" Data="M3,9 L7,13 L15,4" Stroke="#F2EEEE" StrokeThickness="2" Visibility="Collapsed"/>
              </Border>
              <ContentPresenter Margin="8,0,0,0" VerticalAlignment="Center"/>
            </StackPanel>
            <ControlTemplate.Triggers>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="Mark" Property="Visibility" Value="Visible"/>
                <Setter TargetName="Box" Property="Background" Value="#B00012"/>
                <Setter TargetName="Box" Property="BorderBrush" Value="#FF1A1A"/>
              </Trigger>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="Box" Property="BorderBrush" Value="#FF1A1A"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style TargetType="ComboBox">
      <Setter Property="Foreground" Value="#F2EEEE"/>
      <Setter Property="MinHeight" Value="30"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ComboBox">
            <Grid>
              <ToggleButton Focusable="False" ClickMode="Press"
                  IsChecked="{Binding IsDropDownOpen, Mode=TwoWay, RelativeSource={RelativeSource TemplatedParent}}">
                <ToggleButton.Template>
                  <ControlTemplate TargetType="ToggleButton">
                    <Border x:Name="Bd" Background="#0A0A0A" BorderBrush="#2A2A2A" BorderThickness="1" CornerRadius="3">
                      <Path HorizontalAlignment="Right" VerticalAlignment="Center" Margin="0,0,10,0"
                            Data="M0,0 L4,4 L8,0" Stroke="#FF1A1A" StrokeThickness="1.6"/>
                    </Border>
                    <ControlTemplate.Triggers>
                      <Trigger Property="IsMouseOver" Value="True">
                        <Setter TargetName="Bd" Property="BorderBrush" Value="#FF1A1A"/>
                      </Trigger>
                    </ControlTemplate.Triggers>
                  </ControlTemplate>
                </ToggleButton.Template>
              </ToggleButton>
              <ContentPresenter IsHitTestVisible="False" Margin="8,0,26,0" VerticalAlignment="Center"
                  Content="{TemplateBinding SelectionBoxItem}" ContentTemplate="{TemplateBinding SelectionBoxItemTemplate}"/>
              <Popup IsOpen="{TemplateBinding IsDropDownOpen}" Placement="Bottom" AllowsTransparency="True"
                     Focusable="False" PopupAnimation="Fade">
                <Border Background="#0A0A0A" BorderBrush="#FF1A1A" BorderThickness="1" MaxHeight="340"
                        MinWidth="{Binding ActualWidth, RelativeSource={RelativeSource TemplatedParent}}">
                  <ScrollViewer><ItemsPresenter/></ScrollViewer>
                </Border>
              </Popup>
            </Grid>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="ComboBoxItem">
      <Setter Property="Foreground" Value="#C8C8C8"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ComboBoxItem">
            <Border x:Name="Bd" Padding="10,6" Background="Transparent">
              <ContentPresenter/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsHighlighted" Value="True">
                <Setter TargetName="Bd" Property="Background" Value="#2A0A0E"/>
              </Trigger>
              <Trigger Property="IsSelected" Value="True">
                <Setter Property="Foreground" Value="#FF1A1A"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Nav" TargetType="RadioButton">
      <Setter Property="Foreground" Value="#A0A0A0"/>
      <Setter Property="FontSize" Value="14"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="GroupName" Value="Nav"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RadioButton">
            <Border x:Name="Bd" Padding="22,12" BorderThickness="3,0,0,0" BorderBrush="Transparent" Background="Transparent">
              <ContentPresenter/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="Bd" Property="Background" Value="#0F0F0F"/>
              </Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="Bd" Property="BorderBrush" Value="#FF1A1A"/>
                <Setter TargetName="Bd" Property="Background" Value="#151515"/>
                <Setter Property="Foreground" Value="#F2EEEE"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style TargetType="DataGrid">
      <Setter Property="Background" Value="#0A0A0A"/>
      <Setter Property="Foreground" Value="#F2EEEE"/>
      <Setter Property="RowBackground" Value="#0A0A0A"/>
      <Setter Property="AlternatingRowBackground" Value="#101010"/>
      <Setter Property="BorderBrush" Value="#2A2A2A"/>
      <Setter Property="GridLinesVisibility" Value="Horizontal"/>
      <Setter Property="HorizontalGridLinesBrush" Value="#1B1B1B"/>
      <Setter Property="HeadersVisibility" Value="Column"/>
      <Setter Property="RowHeight" Value="34"/>
      <Setter Property="CanUserAddRows" Value="False"/>
      <Setter Property="CanUserDeleteRows" Value="False"/>
      <Setter Property="CanUserSortColumns" Value="False"/>
      <Setter Property="SelectionMode" Value="Single"/>
      <Setter Property="AutoGenerateColumns" Value="False"/>
    </Style>
    <Style TargetType="DataGridColumnHeader">
      <Setter Property="Background" Value="#151515"/>
      <Setter Property="Foreground" Value="#FF1A1A"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Padding" Value="10,8"/>
      <Setter Property="BorderBrush" Value="#2A2A2A"/>
      <Setter Property="BorderThickness" Value="0,0,0,1"/>
    </Style>
    <Style TargetType="DataGridCell">
      <Setter Property="BorderThickness" Value="0"/>
      <Setter Property="Padding" Value="8,0"/>
      <Setter Property="VerticalContentAlignment" Value="Center"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="DataGridCell">
            <Border Background="{TemplateBinding Background}" Padding="{TemplateBinding Padding}">
              <ContentPresenter VerticalAlignment="Center"/>
            </Border>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
      <Style.Triggers>
        <Trigger Property="IsSelected" Value="True">
          <Setter Property="Background" Value="#2A0A0E"/>
          <Setter Property="Foreground" Value="#F2EEEE"/>
        </Trigger>
      </Style.Triggers>
    </Style>
  </Window.Resources>

  <Grid>
    <Grid.RowDefinitions>
      <RowDefinition Height="72"/>
      <RowDefinition Height="*"/>
      <RowDefinition Height="60"/>
    </Grid.RowDefinitions>

    <!-- Header -->
    <Border Grid.Row="0" Background="#0A0A0A" BorderBrush="#2A2A2A" BorderThickness="0,0,0,1">
      <Grid Margin="24,0">
        <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
          <TextBlock Text="THE " FontSize="26" FontWeight="Black" Foreground="#C8C8C8"/>
          <TextBlock Text="VOID" FontSize="26" FontWeight="Black" Foreground="#FF1A1A"/>
          <TextBlock Text="  //  TILING CONTROL" FontSize="13" Foreground="#606060" Margin="6,6,0,0"/>
        </StackPanel>
        <Border x:Name="StatusPill" HorizontalAlignment="Right" VerticalAlignment="Center"
                CornerRadius="14" Padding="16,6" BorderThickness="1">
          <TextBlock x:Name="StatusPillText" FontWeight="Bold" FontSize="12"/>
        </Border>
      </Grid>
    </Border>

    <!-- Body -->
    <Grid Grid.Row="1">
      <Grid.ColumnDefinitions>
        <ColumnDefinition Width="200"/>
        <ColumnDefinition Width="*"/>
      </Grid.ColumnDefinitions>
      <Border Grid.Column="0" Background="#0A0A0A" BorderBrush="#2A2A2A" BorderThickness="0,0,1,0">
        <StackPanel Margin="0,16,0,0">
          <RadioButton x:Name="NavStatus" Style="{StaticResource Nav}" Content="Status" IsChecked="True"/>
          <RadioButton x:Name="NavTheme" Style="{StaticResource Nav}" Content="Theme"/>
          <RadioButton x:Name="NavLayout" Style="{StaticResource Nav}" Content="Layout &amp; Borders"/>
          <RadioButton x:Name="NavWorkspaces" Style="{StaticResource Nav}" Content="Workspaces"/>
          <RadioButton x:Name="NavBar" Style="{StaticResource Nav}" Content="Status Bar"/>
          <RadioButton x:Name="NavHotkeys" Style="{StaticResource Nav}" Content="Hotkeys"/>
        </StackPanel>
      </Border>

      <Grid Grid.Column="1">
        <ScrollViewer x:Name="PageStatus" VerticalScrollBarVisibility="Auto">
          <StackPanel Margin="32,24" x:Name="StatusStack">
            <TextBlock Text="CURRENT STATE" Foreground="#606060" FontSize="12"/>
            <TextBlock x:Name="StateBig" FontSize="54" FontWeight="Black" Margin="0,4,0,0"/>
            <TextBlock x:Name="StateHint" Foreground="#A0A0A0" Margin="0,0,0,24" TextWrapping="Wrap"/>
            <WrapPanel>
              <Button x:Name="BtnOn" Style="{StaticResource Primary}" Content="TURN TILING ON"/>
              <Button x:Name="BtnOff" Content="TURN TILING OFF"/>
              <Button x:Name="BtnStream" Content="STREAM MODE"/>
            </WrapPanel>
            <WrapPanel Margin="0,8,0,0">
              <Button x:Name="BtnReload" Content="Reload config"/>
              <Button x:Name="BtnTray" Content="Launch tray icon"/>
              <Button x:Name="BtnFolder" Content="Open config folder"/>
              <Button x:Name="BtnBackups" Content="Open backups"/>
            </WrapPanel>
            <TextBlock Text="SHORTCUTS" Foreground="#FF1A1A" FontWeight="SemiBold" Margin="0,28,0,8"/>
            <TextBlock Foreground="#A0A0A0" TextWrapping="Wrap" LineHeight="22">
              Alt+Shift+Esc  Stream Mode   ·   Alt+P  pause tiling   ·   Alt+I  all hotkeys<LineBreak/>
              Alt+S  scrolling   ·   Alt+B  BSP   ·   Alt+F  monocle   ·   Alt+1..7  workspaces
            </TextBlock>
          </StackPanel>
        </ScrollViewer>
        <ScrollViewer x:Name="PageTheme" VerticalScrollBarVisibility="Auto" Visibility="Collapsed">
          <StackPanel Margin="32,8,32,24" x:Name="ThemeStack"/>
        </ScrollViewer>
        <ScrollViewer x:Name="PageLayout" VerticalScrollBarVisibility="Auto" Visibility="Collapsed">
          <StackPanel Margin="32,8,32,24" x:Name="LayoutStack"/>
        </ScrollViewer>
        <Grid x:Name="PageWorkspaces" Margin="32,24" Visibility="Collapsed">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
          </Grid.RowDefinitions>
          <StackPanel Orientation="Horizontal" Margin="0,0,0,12">
            <TextBlock Text="MONITOR" Foreground="#FF1A1A" FontWeight="SemiBold" Margin="0,0,12,0"/>
            <ComboBox x:Name="CmbMonitor" Width="260"/>
          </StackPanel>
          <DataGrid x:Name="GridWs" Grid.Row="1">
            <DataGrid.Columns>
              <DataGridTextColumn Header="NAME" Binding="{Binding Name}" Width="2*"/>
              <DataGridComboBoxColumn Header="LAYOUT" SelectedItemBinding="{Binding Layout}" Width="2*"/>
              <DataGridTextColumn Header="SCROLL COLUMNS" Binding="{Binding Columns}" Width="*"/>
              <DataGridCheckBoxColumn Header="CENTER FOCUSED" Binding="{Binding Center}" Width="*"/>
            </DataGrid.Columns>
          </DataGrid>
          <StackPanel Grid.Row="2" Margin="0,12,0,0">
            <WrapPanel>
              <Button x:Name="BtnWsAdd" Content="+ Add workspace"/>
              <Button x:Name="BtnWsRemove" Content="Remove"/>
              <Button x:Name="BtnWsUp" Content="Move up"/>
              <Button x:Name="BtnWsDown" Content="Move down"/>
            </WrapPanel>
            <TextBlock Foreground="#606060" TextWrapping="Wrap"
                       Text="Scroll columns and Center focused only apply to the Scrolling layout. Hotkeys Alt+1..7 map to the first seven workspaces. Workspace changes need Save &amp; Restart."/>
          </StackPanel>
        </Grid>
        <ScrollViewer x:Name="PageBar" VerticalScrollBarVisibility="Auto" Visibility="Collapsed">
          <StackPanel Margin="32,8,32,24" x:Name="BarStack"/>
        </ScrollViewer>
        <Grid x:Name="PageHotkeys" Margin="32,24" Visibility="Collapsed">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
          </Grid.RowDefinitions>
          <TextBlock TextWrapping="Wrap" Foreground="#606060" Margin="0,0,0,10"
                     Text="whkdrc — one binding per line:  modifier + key : command.  Saved to this folder and ~/.config/whkdrc; whkd restarts on save."/>
          <TextBox x:Name="TxtHotkeys" Grid.Row="1" AcceptsReturn="True" AcceptsTab="True" FontFamily="Cascadia Mono, Consolas"
                   FontSize="13" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Auto" TextWrapping="NoWrap"/>
        </Grid>
      </Grid>
    </Grid>

    <!-- Footer -->
    <Border Grid.Row="2" Background="#0A0A0A" BorderBrush="#2A2A2A" BorderThickness="0,1,0,0">
      <Grid Margin="24,0">
        <TextBlock x:Name="Message" Foreground="#606060" TextTrimming="CharacterEllipsis" Margin="0,0,420,0"/>
        <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
          <Button x:Name="BtnRevert" Content="Revert" Margin="0,0,8,0"/>
          <Button x:Name="BtnSave" Content="Save" Margin="0,0,8,0"/>
          <Button x:Name="BtnSaveRestart" Style="{StaticResource Primary}" Content="Save &amp; Restart" Margin="0"/>
        </StackPanel>
      </Grid>
    </Border>
  </Grid>
</Window>
'@

$window = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
$ui = @{}
$xaml.SelectNodes('//*[@*[local-name()="Name"]]') | ForEach-Object {
    $name = $_.GetAttribute('Name', 'http://schemas.microsoft.com/winfx/2006/xaml')
    if ($name) { $ui[$name] = $window.FindName($name) }
}

$brushConverter = New-Object System.Windows.Media.BrushConverter
function Get-Brush($hex) { $brushConverter.ConvertFromString($hex) }
function Test-Hex($hex) { $hex -match '^#[0-9A-Fa-f]{6}$' }

function Show-Message($text, [switch]$IsError) {
    $ui.Message.Text = $text
    $ui.Message.Foreground = Get-Brush ($(if ($IsError) { '#FF2D2D' } else { '#A0A0A0' }))
}

# ---------- control builders ----------
function New-Header($text) {
    $t = New-Object System.Windows.Controls.TextBlock
    $t.Text = $text.ToUpper(); $t.Foreground = Get-Brush '#FF1A1A'; $t.FontWeight = 'SemiBold'
    $t.Margin = '0,22,0,10'
    $t
}
function New-Row($label, $control, $hint) {
    $g = New-Object System.Windows.Controls.Grid
    $g.Margin = '0,0,0,10'
    $c1 = New-Object System.Windows.Controls.ColumnDefinition; $c1.Width = New-Object System.Windows.GridLength 230
    $c2 = New-Object System.Windows.Controls.ColumnDefinition
    $g.ColumnDefinitions.Add($c1); $g.ColumnDefinitions.Add($c2)
    $l = New-Object System.Windows.Controls.TextBlock; $l.Text = $label
    [void]$g.Children.Add($l)
    $p = New-Object System.Windows.Controls.StackPanel; $p.Orientation = 'Horizontal'
    [System.Windows.Controls.Grid]::SetColumn($p, 1)
    [void]$p.Children.Add($control)
    if ($hint) {
        $h = New-Object System.Windows.Controls.TextBlock; $h.Text = $hint; $h.Foreground = Get-Brush '#606060'; $h.Margin = '12,0,0,0'
        [void]$p.Children.Add($h)
    }
    [void]$g.Children.Add($p)
    $g
}
function New-TextBox($width = 120) { $t = New-Object System.Windows.Controls.TextBox; $t.Width = $width; $t }
function New-CheckBox($text = '') { $c = New-Object System.Windows.Controls.CheckBox; $c.Content = $text; $c }
function New-ComboBox($items, $width = 240) {
    $c = New-Object System.Windows.Controls.ComboBox; $c.Width = $width
    foreach ($i in $items) { [void]$c.Items.Add($i) }
    $c
}
# Selects a value, adding it first if the list doesn't have it, so saving never drops an existing setting
function Select-ComboValue($combo, $value) {
    if ($null -eq $value) { return }
    if (-not $combo.Items.Contains($value)) { $combo.Items.Insert(0, $value) }
    $combo.SelectedItem = $value
}

# ---------- Theme page ----------
$paletteBoxes = @{}
$paletteSwatches = @{}
$roleCombos = @{}
$roleSwatches = @{}

[void]$ui.ThemeStack.Children.Add((New-Header 'Palette'))
$paletteGrid = New-Object System.Windows.Controls.Primitives.UniformGrid
$paletteGrid.Columns = 4
for ($i = 0; $i -lt 16; $i++) {
    $key = $BaseKeys[$i]
    $card = New-Object System.Windows.Controls.Border
    $card.Background = Get-Brush '#0A0A0A'; $card.BorderBrush = Get-Brush '#1B1B1B'; $card.BorderThickness = 1
    $card.CornerRadius = 4; $card.Margin = '0,0,10,10'; $card.Padding = 10
    $sp = New-Object System.Windows.Controls.StackPanel
    $swatch = New-Object System.Windows.Controls.Button
    $swatch.Height = 38; $swatch.Margin = '0,0,0,8'; $swatch.Tag = $key; $swatch.ToolTip = 'Click to pick a colour'
    $swatch.Padding = 0
    $swatch.add_Click({
        $k = $this.Tag
        $dlg = New-Object System.Windows.Forms.ColorDialog
        $dlg.FullOpen = $true
        try { $dlg.Color = [System.Drawing.ColorTranslator]::FromHtml($paletteBoxes[$k].Text) } catch {}
        if ($dlg.ShowDialog() -eq 'OK') {
            $paletteBoxes[$k].Text = '#{0:X2}{1:X2}{2:X2}' -f $dlg.Color.R, $dlg.Color.G, $dlg.Color.B
        }
    })
    $name = New-Object System.Windows.Controls.TextBlock
    $name.Text = "$($BaseValues[$i])  ·  $($PaletteNames[$i])"; $name.FontSize = 11; $name.Foreground = Get-Brush '#A0A0A0'
    $box = New-TextBox 0; $box.Width = [double]::NaN; $box.Margin = '0,4,0,0'; $box.Tag = $key
    $box.add_TextChanged({
        $k = $this.Tag
        if (Test-Hex $this.Text) { $paletteSwatches[$k].Background = Get-Brush $this.Text; Update-ThemePreview }
    })
    [void]$sp.Children.Add($swatch); [void]$sp.Children.Add($name); [void]$sp.Children.Add($box)
    $card.Child = $sp
    [void]$paletteGrid.Children.Add($card)
    $paletteBoxes[$key] = $box
    $paletteSwatches[$key] = $swatch
}
[void]$ui.ThemeStack.Children.Add($paletteGrid)

[void]$ui.ThemeStack.Children.Add((New-Header 'Colour roles'))
foreach ($role in $Roles.Keys) {
    $combo = New-ComboBox $BaseValues 120
    $combo.Tag = $role
    $sw = New-Object System.Windows.Controls.Border
    $sw.Width = 26; $sw.Height = 26; $sw.CornerRadius = 3; $sw.Margin = '10,0,0,0'
    $combo.add_SelectionChanged({ Update-ThemePreview })
    $row = New-Row $Roles[$role] $combo
    ($row.Children[1]).Children.Add($sw) | Out-Null
    [void]$ui.ThemeStack.Children.Add($row)
    $roleCombos[$role] = $combo
    $roleSwatches[$role] = $sw
}

[void]$ui.ThemeStack.Children.Add((New-Header 'Preview'))
$preview = New-Object System.Windows.Controls.Border
$preview.Padding = 14; $preview.CornerRadius = 4; $preview.Height = 190
$previewGrid = New-Object System.Windows.Controls.Grid
foreach ($w in 1.3, 1, 1) {
    $cd = New-Object System.Windows.Controls.ColumnDefinition; $cd.Width = New-Object System.Windows.GridLength($w, 'Star')
    $previewGrid.ColumnDefinitions.Add($cd)
}
$previewWindows = @()
foreach ($i in 0..2) {
    $pw = New-Object System.Windows.Controls.Border
    $pw.Margin = '6'; $pw.CornerRadius = 6
    $pt = New-Object System.Windows.Controls.TextBlock
    $pt.HorizontalAlignment = 'Center'; $pt.FontSize = 12
    $pt.Text = @('FOCUSED', 'UNFOCUSED', 'STACK')[$i]
    $pw.Child = $pt
    [System.Windows.Controls.Grid]::SetColumn($pw, $i)
    [void]$previewGrid.Children.Add($pw)
    $previewWindows += $pw
}
$preview.Child = $previewGrid
[void]$ui.ThemeStack.Children.Add($preview)

function Get-RoleHex($role) {
    $sel = $roleCombos[$role].SelectedItem
    if (-not $sel) { return $null }
    $hex = $paletteBoxes[('base_' + $sel.Substring(4).ToLower())].Text
    if (Test-Hex $hex) { $hex } else { $null }
}

function Update-ThemePreview {
    if (-not $roleCombos.Count -or -not $previewWindows) { return }
    foreach ($role in $roleSwatches.Keys) {
        $hex = Get-RoleHex $role
        if ($hex) { $roleSwatches[$role].Background = Get-Brush $hex }
    }
    $bg = $paletteBoxes['base_00'].Text; $fg = $paletteBoxes['base_05'].Text; $panel = $paletteBoxes['base_01'].Text
    if (-not ((Test-Hex $bg) -and (Test-Hex $fg) -and (Test-Hex $panel))) { return }
    $preview.Background = Get-Brush $bg
    $width = 3; [void][int]::TryParse($ui.BorderWidth.Text, [ref]$width)
    $map = 'single_border', 'unfocused_border', 'stack_border'
    for ($i = 0; $i -lt 3; $i++) {
        $hex = Get-RoleHex $map[$i]
        $previewWindows[$i].Background = Get-Brush $panel
        $previewWindows[$i].BorderThickness = [Math]::Max(1, [Math]::Min($width, 12))
        if ($hex) { $previewWindows[$i].BorderBrush = Get-Brush $hex }
        $previewWindows[$i].Child.Foreground = Get-Brush $fg
    }
}

# ---------- Layout page ----------
$ui.ChkBorder = New-CheckBox 'Draw borders'
$ui.BorderWidth = New-TextBox 80
$ui.BorderWidth.add_TextChanged({ Update-ThemePreview })
$ui.BorderOffset = New-TextBox 80
$ui.BorderStyle = New-ComboBox @('Rounded', 'Square', 'System') 160
$ui.WsPadding = New-TextBox 80
$ui.ContainerPadding = New-TextBox 80
$ui.ChkMouseFollows = New-CheckBox 'Mouse follows focus'
$ui.ChkFocusFollows = New-CheckBox 'Focus follows mouse'
$ui.ChkAnim = New-CheckBox 'Animate window movement'
$ui.AnimDuration = New-TextBox 80
$ui.AnimStyle = New-ComboBox $AnimStyles 200
$ui.AnimFps = New-TextBox 80
$ui.ChkTransparency = New-CheckBox 'Fade unfocused windows'
$ui.TransAlpha = New-TextBox 80

$s = $ui.LayoutStack.Children
[void]$s.Add((New-Header 'Borders'))
[void]$s.Add((New-Row 'Borders' $ui.ChkBorder))
[void]$s.Add((New-Row 'Border width' $ui.BorderWidth 'px'))
[void]$s.Add((New-Row 'Border offset' $ui.BorderOffset 'px (negative pulls the border inward)'))
[void]$s.Add((New-Row 'Border style' $ui.BorderStyle))
[void]$s.Add((New-Header 'Gaps'))
[void]$s.Add((New-Row 'Screen edge gap' $ui.WsPadding 'px around each workspace'))
[void]$s.Add((New-Row 'Window gap' $ui.ContainerPadding 'px between windows'))
[void]$s.Add((New-Header 'Focus'))
[void]$s.Add((New-Row 'Mouse' $ui.ChkMouseFollows))
[void]$s.Add((New-Row 'Hover' $ui.ChkFocusFollows))
[void]$s.Add((New-Header 'Animation'))
[void]$s.Add((New-Row 'Animation' $ui.ChkAnim))
[void]$s.Add((New-Row 'Duration' $ui.AnimDuration 'ms'))
[void]$s.Add((New-Row 'Easing' $ui.AnimStyle))
[void]$s.Add((New-Row 'Frame rate' $ui.AnimFps 'fps'))
[void]$s.Add((New-Header 'Transparency'))
[void]$s.Add((New-Row 'Transparency' $ui.ChkTransparency))
[void]$s.Add((New-Row 'Unfocused opacity' $ui.TransAlpha '0-255'))

# ---------- Bar page ----------
# komorebi-bar resolves fonts by its own names, so offer exactly those
$fontNames = & 'C:\Program Files\komorebi\bin\komorebi-bar.exe' --fonts 2>$null | Where-Object { $_ } | Sort-Object -Unique
if (-not $fontNames) { $fontNames = [System.Windows.Media.Fonts]::SystemFontFamilies | ForEach-Object { $_.Source } | Sort-Object -Unique }
$ui.BarFont = New-ComboBox $fontNames 280
$ui.BarFontSize = New-TextBox 80
$ui.BarHeight = New-TextBox 80
$ui.BarAlpha = New-TextBox 80
$widgetChecks = [ordered]@{}

$s = $ui.BarStack.Children
[void]$s.Add((New-Header 'Appearance (all monitors)'))
[void]$s.Add((New-Row 'Font' $ui.BarFont))
[void]$s.Add((New-Row 'Font size' $ui.BarFontSize 'pt'))
[void]$s.Add((New-Row 'Bar height' $ui.BarHeight 'px'))
[void]$s.Add((New-Row 'Bar opacity' $ui.BarAlpha '0-255'))
[void]$s.Add((New-Header 'Right side widgets'))
$wp = New-Object System.Windows.Controls.WrapPanel
foreach ($w in $Widgets) {
    $c = New-CheckBox $w; $c.Margin = '0,0,24,12'; $c.Width = 130
    $widgetChecks[$w] = $c
    [void]$wp.Children.Add($c)
}
[void]$s.Add($wp)
$hint = New-Object System.Windows.Controls.TextBlock
$hint.Text = 'Bar colours follow the Theme palette. Workspaces, layout and focused window are always shown on the left.'
$hint.Foreground = Get-Brush '#606060'; $hint.TextWrapping = 'Wrap'; $hint.Margin = '0,8,0,0'
[void]$s.Add($hint)

# ---------- Workspaces page ----------
$ui.GridWs.Columns[1].ItemsSource = $Layouts
$wsCollections = @{}

# ---------- load / save ----------
function Import-Config {
    $script:cfg = Read-Json $KomorebiPath
    $script:bars = @{}
    foreach ($p in $BarPaths) { $script:bars[$p] = Read-Json $p }

    $theme = $cfg.theme
    foreach ($k in $BaseKeys) { $paletteBoxes[$k].Text = Get-Prop $theme.colours $k '#000000' }
    $defaults = @{ single_border = 'Base0D'; stack_border = 'Base0B'; monocle_border = 'Base0F'; floating_border = 'Base09'; unfocused_border = 'Base01'; unfocused_locked_border = 'Base08'; stackbar_background = 'Base01'; stackbar_focused_text = 'Base0B'; stackbar_unfocused_text = 'Base05'; bar_accent = 'Base0D' }
    foreach ($role in $Roles.Keys) { Select-ComboValue $roleCombos[$role] (Get-Prop $theme $role $defaults[$role]) }

    $ui.ChkBorder.IsChecked = [bool](Get-Prop $cfg 'border' $true)
    $ui.BorderWidth.Text = Get-Prop $cfg 'border_width' 3
    $ui.BorderOffset.Text = Get-Prop $cfg 'border_offset' -1
    Select-ComboValue $ui.BorderStyle (Get-Prop $cfg 'border_style' 'Rounded')
    $ui.WsPadding.Text = Get-Prop $cfg 'default_workspace_padding' 14
    $ui.ContainerPadding.Text = Get-Prop $cfg 'default_container_padding' 10
    $ui.ChkMouseFollows.IsChecked = [bool](Get-Prop $cfg 'mouse_follows_focus' $true)
    $ui.ChkFocusFollows.IsChecked = (Get-Prop $cfg 'focus_follows_mouse' $null) -ne $null
    $anim = Get-Prop $cfg 'animation' $null
    $ui.ChkAnim.IsChecked = [bool](Get-Prop $anim 'enabled' $false)
    $ui.AnimDuration.Text = Get-Prop $anim 'duration' 220
    Select-ComboValue $ui.AnimStyle (Get-Prop $anim 'style' 'EaseOutCubic')
    $ui.AnimFps.Text = Get-Prop $anim 'fps' 60
    $ui.ChkTransparency.IsChecked = [bool](Get-Prop $cfg 'transparency' $false)
    $ui.TransAlpha.Text = Get-Prop $cfg 'transparency_alpha' 225

    $ui.CmbMonitor.Items.Clear()
    $wsCollections.Clear()
    for ($m = 0; $m -lt @($cfg.monitors).Count; $m++) {
        $col = New-Object 'System.Collections.ObjectModel.ObservableCollection[VoidWorkspace]'
        foreach ($w in @($cfg.monitors[$m].workspaces)) {
            $o = New-Object VoidWorkspace
            $o.Name = $w.name; $o.Layout = Get-Prop $w 'layout' 'BSP'
            $scroll = Get-Prop (Get-Prop $w 'layout_options' $null) 'scrolling' $null
            $o.Columns = Get-Prop $scroll 'columns' 2
            $o.Center = [bool](Get-Prop $scroll 'center_focused_column' $false)
            $col.Add($o)
        }
        $wsCollections[$m] = $col
        [void]$ui.CmbMonitor.Items.Add($(if ($m -eq 0) { 'Monitor 0  (lower screen)' } elseif ($m -eq 1) { 'Monitor 1  (top screen)' } else { "Monitor $m" }))
    }
    $ui.CmbMonitor.SelectedIndex = 0

    $bar = $bars[$BarPaths[0]]
    Select-ComboValue $ui.BarFont (Get-Prop $bar 'font_family' 'Segoe UI')
    $ui.BarFontSize.Text = Get-Prop $bar 'font_size' 13
    $ui.BarHeight.Text = Get-Prop $bar 'height' 34
    $ui.BarAlpha.Text = Get-Prop $bar 'transparency_alpha' 235
    foreach ($w in $Widgets) {
        $entry = @($bar.right_widgets) | Where-Object { $_.PSObject.Properties[$w] } | Select-Object -First 1
        $widgetChecks[$w].IsChecked = [bool]($entry -and $entry.$w.enable)
    }

    $ui.TxtHotkeys.Text = [IO.File]::ReadAllText($WhkdPath)
    $script:savedHotkeys = $ui.TxtHotkeys.Text
    Update-ThemePreview
}

function Get-Int($box, $label, $min, $max) {
    $v = 0
    if (-not [int]::TryParse($box.Text.Trim(), [ref]$v) -or $v -lt $min -or $v -gt $max) {
        throw "$label must be a whole number from $min to $max."
    }
    $v
}

function Export-Config {
    [void]$ui.GridWs.CommitEdit('Row', $true)

    # validate before touching any file
    foreach ($k in $BaseKeys) { if (-not (Test-Hex $paletteBoxes[$k].Text)) { throw "Colour $k must look like #RRGGBB." } }
    $borderWidth = Get-Int $ui.BorderWidth 'Border width' 0 40
    $borderOffset = Get-Int $ui.BorderOffset 'Border offset' -40 40
    $wsPad = Get-Int $ui.WsPadding 'Screen edge gap' 0 200
    $conPad = Get-Int $ui.ContainerPadding 'Window gap' 0 200
    $animDur = Get-Int $ui.AnimDuration 'Animation duration' 0 5000
    $animFps = Get-Int $ui.AnimFps 'Animation frame rate' 1 360
    $alpha = Get-Int $ui.TransAlpha 'Unfocused opacity' 0 255
    $barSize = Get-Int $ui.BarFontSize 'Bar font size' 6 48
    $barHeight = Get-Int $ui.BarHeight 'Bar height' 16 120
    $barAlpha = Get-Int $ui.BarAlpha 'Bar opacity' 0 255
    foreach ($m in $wsCollections.Keys) {
        if ($wsCollections[$m].Count -eq 0) { throw "Monitor $m needs at least one workspace." }
        foreach ($w in $wsCollections[$m]) {
            if ([string]::IsNullOrWhiteSpace($w.Name)) { throw "Every workspace on monitor $m needs a name." }
            if ($w.Columns -lt 1 -or $w.Columns -gt 8) { throw "Scroll columns for '$($w.Name)' must be 1-8." }
        }
    }

    $colours = [ordered]@{}
    foreach ($k in $BaseKeys) { $colours[$k] = $paletteBoxes[$k].Text.ToUpper() }
    $colours = [pscustomobject]$colours

    $theme = $cfg.theme
    Set-Prop $theme 'palette' 'Custom'
    if ($theme.PSObject.Properties['name']) { $theme.PSObject.Properties.Remove('name') }
    Set-Prop $theme 'colours' $colours
    foreach ($role in $Roles.Keys) { Set-Prop $theme $role $roleCombos[$role].SelectedItem }

    Set-Prop $cfg 'border' ([bool]$ui.ChkBorder.IsChecked)
    Set-Prop $cfg 'border_width' $borderWidth
    Set-Prop $cfg 'border_offset' $borderOffset
    Set-Prop $cfg 'border_style' $ui.BorderStyle.SelectedItem
    Set-Prop $cfg 'default_workspace_padding' $wsPad
    Set-Prop $cfg 'default_container_padding' $conPad
    Set-Prop $cfg 'mouse_follows_focus' ([bool]$ui.ChkMouseFollows.IsChecked)
    if ($ui.ChkFocusFollows.IsChecked) { Set-Prop $cfg 'focus_follows_mouse' 'Windows' }
    elseif ($cfg.PSObject.Properties['focus_follows_mouse']) { $cfg.PSObject.Properties.Remove('focus_follows_mouse') }
    Set-Prop $cfg 'animation' ([pscustomobject][ordered]@{ enabled = [bool]$ui.ChkAnim.IsChecked; style = $ui.AnimStyle.SelectedItem; duration = $animDur; fps = $animFps })
    Set-Prop $cfg 'transparency' ([bool]$ui.ChkTransparency.IsChecked)
    Set-Prop $cfg 'transparency_alpha' $alpha

    for ($m = 0; $m -lt @($cfg.monitors).Count; $m++) {
        $old = @($cfg.monitors[$m].workspaces)
        $new = @()
        foreach ($w in $wsCollections[$m]) {
            # keep any extra settings a workspace already had
            $o = $old | Where-Object { $_.name -eq $w.Name } | Select-Object -First 1
            if (-not $o) { $o = [pscustomobject]@{} }
            Set-Prop $o 'name' $w.Name.Trim()
            Set-Prop $o 'layout' $w.Layout
            if ($w.Layout -eq 'Scrolling') {
                Set-Prop $o 'layout_options' ([pscustomobject]@{ scrolling = [pscustomobject][ordered]@{ columns = $w.Columns; center_focused_column = $w.Center } })
            } elseif ($o.PSObject.Properties['layout_options']) {
                $o.PSObject.Properties.Remove('layout_options')
            }
            $new += $o
        }
        Set-Prop $cfg.monitors[$m] 'workspaces' $new
    }

    foreach ($p in $BarPaths) {
        $bar = $bars[$p]
        Set-Prop $bar 'font_family' $ui.BarFont.SelectedItem
        Set-Prop $bar 'font_size' $barSize
        Set-Prop $bar 'height' $barHeight
        Set-Prop $bar 'transparency_alpha' $barAlpha
        Set-Prop $bar 'theme' ([pscustomobject][ordered]@{ palette = 'Custom'; colours = $colours; accent = $roleCombos['bar_accent'].SelectedItem })
        $right = [System.Collections.ArrayList]@(@($bar.right_widgets) | Where-Object { $_ })
        foreach ($w in $Widgets) {
            $entry = $right | Where-Object { $_.PSObject.Properties[$w] } | Select-Object -First 1
            $on = [bool]$widgetChecks[$w].IsChecked
            if ($entry) { Set-Prop $entry.$w 'enable' $on }
            elseif ($on) { [void]$right.Add([pscustomobject]@{ $w = [pscustomobject]@{ enable = $true } }) }
        }
        Set-Prop $bar 'right_widgets' @($right)
    }

    # back up, then write
    $backup = Join-Path $VoidHome ('backups\' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
    New-Item -ItemType Directory -Force $backup | Out-Null
    Copy-Item (@($KomorebiPath, $WhkdPath) + $BarPaths) $backup

    Write-Json $cfg $KomorebiPath
    foreach ($p in $BarPaths) { Write-Json $bars[$p] $p }
    $hotkeysChanged = $ui.TxtHotkeys.Text -ne $script:savedHotkeys
    [IO.File]::WriteAllText($WhkdPath, $ui.TxtHotkeys.Text, (New-Object Text.UTF8Encoding $false))
    $script:savedHotkeys = $ui.TxtHotkeys.Text
    $hotkeysChanged
}

function Invoke-Busy([scriptblock]$action) {
    $window.Cursor = [System.Windows.Input.Cursors]::Wait
    try { & $action } catch { Show-Message $_.Exception.Message -IsError } finally { $window.Cursor = $null; Update-Status }
}

# ---------- status ----------
function Update-Status {
    $state = Get-TilingState
    switch ($state) {
        'ON' { $c = '#FF1A1A'; $label = 'TILING ON'; $hint = 'komorebi is managing your windows. Alt+Shift+Esc drops into Stream Mode.' }
        'STREAM' { $c = '#8B0000'; $label = 'STREAM MODE'; $hint = 'Tiling is stopped and windows are back to normal. Turn tiling on to leave Stream Mode.' }
        default { $c = '#606060'; $label = 'TILING OFF'; $hint = 'komorebi is not running.' }
    }
    $ui.StateBig.Text = $label; $ui.StateBig.Foreground = Get-Brush $c
    $ui.StateHint.Text = $hint
    $ui.StatusPillText.Text = $label; $ui.StatusPillText.Foreground = Get-Brush $c
    $ui.StatusPill.BorderBrush = Get-Brush $c
    $ui.BtnOn.IsEnabled = $state -ne 'ON'
    $ui.BtnOff.IsEnabled = $state -eq 'ON'
    $ui.BtnStream.IsEnabled = $state -ne 'STREAM'
    $ui.BtnReload.IsEnabled = $state -eq 'ON'
}

# ---------- events ----------
$pages = @{ NavStatus = 'PageStatus'; NavTheme = 'PageTheme'; NavLayout = 'PageLayout'; NavWorkspaces = 'PageWorkspaces'; NavBar = 'PageBar'; NavHotkeys = 'PageHotkeys' }
foreach ($nav in $pages.Keys) {
    $ui[$nav].Tag = $pages[$nav]
    $ui[$nav].add_Checked({
        foreach ($p in $pages.Values) { $ui[$p].Visibility = 'Collapsed' }
        $ui[$this.Tag].Visibility = 'Visible'
    })
}

$ui.CmbMonitor.add_SelectionChanged({
    $i = $ui.CmbMonitor.SelectedIndex
    if ($i -ge 0) { [void]$ui.GridWs.CommitEdit('Row', $true); $ui.GridWs.ItemsSource = $wsCollections[$i] }
})
$ui.BtnWsAdd.add_Click({
    $col = $wsCollections[$ui.CmbMonitor.SelectedIndex]
    $o = New-Object VoidWorkspace; $o.Name = "WS$($col.Count + 1)"; $o.Layout = 'Scrolling'; $o.Columns = 2
    $col.Add($o); $ui.GridWs.SelectedItem = $o
})
$ui.BtnWsRemove.add_Click({
    $col = $wsCollections[$ui.CmbMonitor.SelectedIndex]
    if ($ui.GridWs.SelectedItem -and $col.Count -gt 1) { [void]$col.Remove($ui.GridWs.SelectedItem) }
})
$ui.BtnWsUp.add_Click({
    $col = $wsCollections[$ui.CmbMonitor.SelectedIndex]; $i = $ui.GridWs.SelectedIndex
    if ($i -gt 0) { $col.Move($i, $i - 1) }
})
$ui.BtnWsDown.add_Click({
    $col = $wsCollections[$ui.CmbMonitor.SelectedIndex]; $i = $ui.GridWs.SelectedIndex
    if ($i -ge 0 -and $i -lt $col.Count - 1) { $col.Move($i, $i + 1) }
})

$ui.BtnOn.add_Click({ Invoke-Busy { Start-Tiling; Show-Message 'Tiling started.' } })
$ui.BtnOff.add_Click({ Invoke-Busy { Stop-Tiling; Show-Message 'Tiling stopped. Windows restored.' } })
$ui.BtnStream.add_Click({ Invoke-Busy { Enter-StreamMode; Show-Message 'STREAM MODE: tiling stopped, windows restored.' } })
$ui.BtnReload.add_Click({ Invoke-Busy { Invoke-ReloadConfig; Show-Message 'Config reloaded.' } })
$ui.BtnTray.add_Click({ Start-Process (Join-Path $VoidHome 'THE VOID Tiling.lnk'); Show-Message 'Tray icon launched (it stays single-instance).' })
$ui.BtnFolder.add_Click({ Start-Process explorer $VoidHome })
$ui.BtnBackups.add_Click({
    $b = Join-Path $VoidHome 'backups'; New-Item -ItemType Directory -Force $b | Out-Null; Start-Process explorer $b
})

$ui.BtnRevert.add_Click({ Invoke-Busy { Import-Config; Show-Message 'Reverted to the saved files.' } })
$ui.BtnSave.add_Click({
    Invoke-Busy {
        $hotkeysChanged = Export-Config
        Invoke-ReloadConfig
        if ($hotkeysChanged) { Restart-Hotkeys }
        Show-Message ("Saved $(Get-Date -Format 'HH:mm:ss'). " + $(if (Test-Tiling) { 'Theme and gaps applied live; workspace changes need Save & Restart.' } else { 'Tiling is off: changes apply next time it starts.' }))
    }
})
$ui.BtnSaveRestart.add_Click({
    Invoke-Busy {
        [void](Export-Config)
        if ((Get-TilingState) -eq 'STREAM') {
            Show-Message "Saved $(Get-Date -Format 'HH:mm:ss'). Still in Stream Mode, so tiling was not restarted."
        } else {
            Stop-Tiling; Start-Tiling
            Show-Message "Saved and restarted $(Get-Date -Format 'HH:mm:ss')."
        }
    }
})

$timer = New-Object System.Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromSeconds(2)
$timer.add_Tick({ Update-Status })
$timer.Start()

try {
    Import-Config
    Show-Message "Editing $VoidHome"
} catch {
    Show-Message "Could not read config: $($_.Exception.Message)" -IsError
}
Update-Status
[void]$window.ShowDialog()
$timer.Stop()
$mutex.ReleaseMutex()
