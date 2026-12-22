// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <QKeyEvent>
#include <QMouseEvent>
#include <QPainter>
#include <QScreen>
#include <QWidget>
#include <functional>

// Freeze each display before showing any overlays. Selection coordinates are
// logical pixels, but PNGs must contain the original display pixels.
class RegionSelector final : public QWidget
{
public:
    using Completion = std::function<void(QPixmap)>;

    RegionSelector(QScreen* screen, QPixmap frame, Completion finish)
        : QWidget(nullptr, Qt::FramelessWindowHint | Qt::WindowStaysOnTopHint | Qt::Tool)
        , frame_(std::move(frame))
        , finish_(std::move(finish))
    {
        setScreen(screen);
        setGeometry(screen->geometry());
        setCursor(Qt::CrossCursor);
        setFocusPolicy(Qt::StrongFocus);
        setAttribute(Qt::WA_OpaquePaintEvent);
    }

    static QRect pixelRegion(QRectF selection, const QPixmap& frame)
    {
        const auto ratio = frame.devicePixelRatio();
        const auto area = selection.normalized();
        const QPoint tl = (area.topLeft() * ratio).toPoint();
        const QPoint br = (area.bottomRight() * ratio).toPoint();
        return QRect(tl, QSize(br.x() - tl.x(), br.y() - tl.y())).intersected(frame.rect());
    }

protected:
    void paintEvent(QPaintEvent*) override
    {
        QPainter painter(this);
        painter.drawPixmap(0, 0, frame_);
        const auto selection = QRectF(start_, end_).normalized().toAlignedRect();
        painter.setClipRegion(QRegion(rect()).subtracted(QRegion(selection)));
        painter.fillRect(rect(), QColor(0, 0, 0, 92));
        painter.setClipping(false);
        if (!selection.isEmpty()) {
            painter.setPen(QPen(QColor("#07c160"), 2));
            painter.drawRect(selection);
        }
    }

    void mousePressEvent(QMouseEvent* event) override
    {
        if (event->button() == Qt::RightButton) {
            finish_({});
        } else if (event->button() == Qt::LeftButton) {
            dragging_ = true;
            start_ = end_ = event->position();
            update();
        }
    }

    void mouseMoveEvent(QMouseEvent* event) override
    {
        if (dragging_) {
            end_ = event->position();
            update();
        }
    }

    void mouseReleaseEvent(QMouseEvent* event) override
    {
        if (!dragging_ || event->button() != Qt::LeftButton)
            return;
        dragging_ = false;
        const auto crop = pixelRegion(QRectF(start_, event->position()), frame_);
        finish_(crop.width() > 1 && crop.height() > 1 ? frame_.copy(crop) : QPixmap());
    }

    void keyPressEvent(QKeyEvent* event) override
    {
        if (event->key() == Qt::Key_Escape)
            finish_({});
        else
            QWidget::keyPressEvent(event);
    }

private:
    QPixmap frame_;
    Completion finish_;
    QPointF start_, end_;
    bool dragging_ {false};
};
