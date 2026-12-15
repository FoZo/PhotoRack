import { useI18n } from '../i18n'
import { Dialog } from './Dialog'

/** Keyboard shortcut reference shown with "?" in the viewer and in grids. */
export function ShortcutsHelp({ open, onClose }: { open: boolean; onClose: () => void }) {
  const { t } = useI18n()
  return (
    <Dialog open={open} onClose={onClose} title={t('lb.helpTitle')}>
        <dl className="shortcuts">
          {([
            ['Left / Right', t('lb.keyNav')],
            ['Home / End', t('lb.keyEnds')],
            ['Arrows (zoomed)', t('lb.keyPan')],
            ['Shift + Left / Right', t('lb.keySeek')],
            ['Space', t('lb.keyPlay')],
            ['+ / - / 0 / 1', t('lb.keyZoom')],
            ['F', t('lb.keyFav')],
            ['I', t('lb.keyInfo')],
            ['Shift + F', t('lb.keyFull')],
            ['S', t('lb.keySlide')],
            ['T', t('lb.keyStrip')],
            ['E', t('lb.keyTools')],
            ['Delete', t('lb.keyDelete')],
            ['Esc', t('lb.keyClose')],
            [t('lb.click'), t('lb.keyToggleBar')],
          ] as [string, string][]).map(([k, d]) => (
            <div key={k}>
              <dt><kbd>{k}</kbd></dt>
              <dd>{d}</dd>
            </div>
          ))}
        </dl>
        <h3 className="subhead">{t('grid.helpTitle')}</h3>
        <dl className="shortcuts">
          {([
            ['Arrows', t('grid.keyMove')],
            ['Enter', t('grid.keyOpen')],
            ['Space', t('grid.keySelect')],
            ['Shift + Arrows', t('grid.keyExtend')],
            ['Ctrl/Cmd + A', t('grid.keyAll')],
            ['Esc', t('grid.keyClear')],
            ['PageUp / PageDown / Home / End', t('grid.keyScroll')],
            ['Backspace / Alt + Up', t('grid.keyParent')],
            ['Delete', t('grid.keyDelete')],
            ['Ctrl/Cmd + X / C / V', t('grid.keyClipboard')],
            ['[', t('grid.keyToggleNav')],
          ] as [string, string][]).map(([k, d]) => (
            <div key={k}>
              <dt><kbd>{k}</kbd></dt>
              <dd>{d}</dd>
            </div>
          ))}
        </dl>
    </Dialog>
  )
}
