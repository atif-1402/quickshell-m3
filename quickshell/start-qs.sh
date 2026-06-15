#!/bin/bash

# Kill any existing quickshell instances
pkill -x quickshell 2>/dev/null
sleep 0.5

QS_LOG_RULES="*.warning=false"

# Launch desktop shell pieces and the AI panel
quickshell --log-rules "$QS_LOG_RULES" -d -p ~/.config/quickshell/bar
quickshell --log-rules "$QS_LOG_RULES" -d -p ~/.config/quickshell/clock
quickshell --log-rules "$QS_LOG_RULES" -d -p ~/.config/quickshell/frame
quickshell --log-rules "$QS_LOG_RULES" -d -p ~/.config/quickshell/osd
quickshell --log-rules "$QS_LOG_RULES" -d -p ~/.config/quickshell/ai-panel

sleep 0.2
if [ -x "$HOME/.config/omarchy/hooks/theme-set.d/90-quickshell.sh" ]; then
  "$HOME/.config/omarchy/hooks/theme-set.d/90-quickshell.sh"
fi
