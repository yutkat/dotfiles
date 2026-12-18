if [[ -f $ZRCDIR/pluginconfig/p10k.zsh ]]; then
	source $ZRCDIR/pluginconfig/p10k.zsh
	# The first precmd ran before the theme loaded. Render it before zinit redraws.
	if zle && (($+functions[_p9k_precmd])); then
		_p9k_precmd
	fi
fi
